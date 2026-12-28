--!strict
-- ogre: l'Orco Tarantolone, the sandbox's dancing boss (docs/SPOSI_E_ORCO.it.md, section 3).
--
-- A giant who cannot stop dancing: the music of the machine got stuck in him when the world broke, and he danced
-- a village flat. He is fought on the beat of his music. The server keeps the time of his dances and tells every
-- player near him what he is dancing and when it started; a player's machine draws his health, the track of the
-- beats under the screen (the dots come to the circle; the yellow one is the strong beat) and his shockwaves.
--
--   Valzer      (phase 1)  wide turns; on the first beat of every other bar a sweep of his arms all round him.
--   Tarantella  (phase 2)  hops; on the fourth beat of every bar he stamps: a ring runs out along the ground.
--   Break dance (phase 3)  spins on his head, then rolls across the square at whoever he picked, through the ruins.
--
-- After every dance he bows (inchino) and the bell slides over his eyes: for three seconds his blows land double.
-- Out of it a blow does little: he is dancing. An attack that passes over a player in the air (a jump over the ring,
-- over the sweep) is a "contrattempo": that player's next blow is half as strong again. The bell he wears struck by
-- an arrow, or by a blow from the air, stuns him for a bar. Beaten, he sits down among the rubble, takes the bell
-- off and holds it out: whoever dealt the last blow chooses to forgive him (he stays, the village's labourer) or
-- to send him away. ogre:beaten tells the other mods.
--
-- He can be beaten without a blow too: whoever is fighting him challenges him to a dance-off (ballo.luau), three
-- rounds of keys pressed on the beat, on a screen split between the two. More points than him, and he sits down as if
-- beaten in the fight; fewer, and the fight goes on where it was. Meanwhile he strikes nobody and nobody strikes him.
--
-- He is ten nodes tall, and a tree in his way does not stop him: he knocks it over (topple). It comes down away from
-- him, drawn by the players' machines while it falls, and its trunk is left lying on the ground.
--
-- Where he is: the square of Borgo Campana, one ruined village a world (mods/villages tells where, villages:borgo).
-- Before that is known, or for a test, /orco puts him in front of an admin. His model: tools/creature_cubes.py
-- `ogre` (creatures_ogre.py, ogre_clips.py, whose BEATS are copied below). His sounds: tools/make_ogre_sounds.py.

local side = core.side()
local ballo = require("@self/ballo")
local serving = side ~= "client"
local drawing = side ~= "server"

-- The dances: clip, seconds the dance lasts (whole clips), seconds of a beat, and the strong beats in one clip
-- (tools/ogre_clips.py BEATS) with the length of that clip. A dance's music is a loop of the same length.
type Dance = { len: number, beat: number, clip_len: number, strong: { number }, music: string? }
local DANCES: { [string]: Dance } = {
    valzer = { len = 12.0, beat = 2 / 3, clip_len = 6.0, strong = { 0.0, 2.0, 4.0 }, music = "ogre:valzer" },
    tarantella = { len = 8.0, beat = 0.5, clip_len = 4.0, strong = { 1.5, 3.5 }, music = "ogre:tarantella" },
    breakdance = { len = 8.0, beat = 0.5, clip_len = 8.0, strong = { 1.5, 3.5, 5.5, 7.5 }, music = "ogre:breakdance" },
    inchino = { len = 3.0, beat = 0.5, clip_len = 3.0, strong = {} },
    stordito = { len = 2.0, beat = 0.5, clip_len = 2.0, strong = {} },
    idle = { len = 4.0, beat = 0.5, clip_len = 4.0, strong = {}, music = "ogre:tamburi" },
}
-- Each phase's round of dances.
local ROUNDS: { { string } } = {
    { "valzer", "inchino" },
    { "tarantella", "inchino", "valzer", "inchino" },
    { "breakdance", "inchino", "tarantella", "inchino" },
}
local PHASE_NAMES = { "Valzer", "Tarantella", "Break dance" }

local NAME = "L'Orco Tarantolone"
local NEAR = 28           -- a player this near him wakes him to fight
local FAR = 72            -- with nobody this near for GIVE_UP seconds he goes back to dancing alone, healed
local GIVE_UP = 12.0
local LEASH = 26          -- how far from his home he goes after anybody
local HP_BASE, HP_MORE = 600, 0.6   -- his health, and how much more for each player past the first
local BIG = 10000         -- the engine's health on him, put back every tick: his own is kept here

-- What the client draws needs these too.
local WAVE_SPEED, WAVE_REACH, WAVE_BAND = 9.0, 22.0, 1.1     -- the tarantella's ring
local SMALL_REACH = 13.0                                     -- the break dance's
local SWEEP_R = 8.5                                          -- the valzer's arms
local ROLL_SPEED, ROLL_R = 7.5, 4.5                          -- the break dance's roll

-- What a blow of his takes off a player without armour, of the 20 they have: iron takes three fifths off it, diamond
-- four. And how long before it each is shown on the ground, in red (the client's "zone").
local HURTS = { sweep = 14, wave = 12, spin = 16, roll = 24, tread = 10 }
local LEAD = 1.2
local TREAD_R = 2.5       -- under his feet as he goes
local ROLL_AIM = 2.5      -- seconds into the break dance: where he will roll is settled, and shown
local BLADE = 5.5         -- how near his middle a blow by hand reaches him: some 3 nodes from his belly

-- He goes ahead in the dances of this pace, in nodes a second: the clip of that name with "_passi" after it, whose
-- feet stay on the ground at just this speed (tools/ogre_clips.py DANCED), and WALK for the walk.
local PACE: { [string]: number } = { valzer = 1.2, tarantella = 1.2 }
local PACE_EVERY: { [string]: number } = { valzer = 6.0, tarantella = 4.0 }    -- he goes or stays for this long: whole turns, whole bars
local WALK = 2.2

-- The trees he knocks over: tools/make_tree_cubes.py draws "ogre:<wood>_log" and "ogre:<wood>_leaves".
local WOODS = { "oak", "birch", "spruce", "jungle", "acacia", "dark_oak" }
local FALL = 1.3          -- seconds a tree takes to come down
local WAYS: { { number } } = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

local heard: (string) -> () = function(_) end
local said: (number, string) -> () = function(_, _) end        -- a player's machine to the server, about the dance-off

if serving then
    local MODEL = core.register_model("ogre:ogre", "ogre.gltf")
    core.register_model("ogre:statuette_ogre_held", "statuette_ogre_held.gltf")
    for _, w in WOODS do
        core.register_model(`ogre:{w}_log`, `{w}_log.gltf`)
        core.register_model(`ogre:{w}_leaves`, `{w}_leaves.gltf`)
    end
    core.register_item("ogre:statuette_ogre", 16)
    local KIND = "ogre:ogre"
    core.ecs.component(KIND, { "hp" })
    -- The bell he wore as a hat, given to whoever beat him: the village's, for its bell tower (mods/villagers).
    local BELL = core.register_node("ogre:campana", 196, 150, 60, true, 0, "", 0, 2.0, "metal")
    core.node_box(BELL, 0.1, 0.0, 0.1, 0.9, 0.95, 0.9)
    core.register_model("ogre:campana_held", "campana_held.gltf")
    core.command("orco", "[lotta|fase2|fase3|ballo|resa|perdona|caccia|casa|nuovo|via|<clip>] -- the dancing ogre, to try him",
                 "admin")
    core.page_register("ogre", "L'Orco Tarantolone")
    core.net.open()

    core.event.define("ogre:beaten", { fields = { player = "number", forgiven = "boolean", x = "number", y = "number",
                                                  z = "number", council = "string" }, cancellable = false })

    -- How he stands with the village, said now and then: at the wedding (mods/wedding) he dances if he was forgiven.
    core.event.define("ogre:stands", { fields = { state = "string" }, cancellable = false })

    local function tell(player: number, text: string)
        if drawing then heard(text) else core.net.send(player, text) end
    end

    -- ------------------------------------------------------------ his state

    -- "wild": dancing alone on the square, or fighting; "beaten": sitting with the bell out; "forgiven": he works
    -- in the village; "gone": sent away. Kept with his home in the storage.
    local state = core.storage_get("state")
    if state == "" then state = "wild" end
    local home: { number }? = nil
    do
        local h = string.split(core.storage_get("home"), ",")
        local x, y, z = tonumber(h[1]), tonumber(h[2]), tonumber(h[3])
        if x and y and z then home = { x, y, z } end
    end
    local test = false          -- he was put there by /orco: nothing he does is kept

    local ogre = 0
    local ox, oy, oz, facing = 0.0, 0.0, 0.0, 0.0
    local clock = 0.0
    local fighting = false
    local phase = 1
    local hp, whole = HP_BASE, HP_BASE
    local round_at = 1
    local dance, dance_t0 = "idle", 0.0
    local fixed: string? = nil          -- a dance asked for by /orco, on and on
    local music = 0                     -- the sound loop
    local music_range = 0               -- how far it is heard, for mods/music's music:quiet
    local alone_since = 0.0
    local roll_dx, roll_dz = 0.0, 0.0
    local stunned_until, bell_ready = 0.0, 0.0
    local last_hitter: number? = nil
    local fighters: { [number]: boolean } = {}     -- whoever came near while he fought: the council
    local told: { [number]: string } = {}          -- the last hp line each player was sent
    local swift: { [number]: boolean } = {}        -- a contrattempo waiting for that player's next blow
    local struck: { [number]: number } = {}        -- player -> when an attack last struck them (one at a time)
    local waves: { { number } } = {}               -- x, y, z, t0, reach; who each has passed is in passed
    local passed: { [number]: { [number]: boolean } } = {}
    local hit_seen = 0                              -- blows core:hit reported since the last tick
    local beats_done = 0                            -- strong beats of this dance already acted on
    local shown: { [number]: { number } } = {}      -- strong beat -> x, y, z of the area shown for it: there it falls
    local beats_shown = 0
    local roll_left = -1.0                          -- nodes still to roll; under 0 not aimed yet
    local sat_until = 0.0
    local going = false                             -- the dance's "_passi" clip: he goes ahead
    local paced = 0                                 -- how many of its PACE_EVERY have been decided
    local felt_x, felt_z = math.huge, math.huge     -- where he last looked for trees

    local says_in = 0.0
    core.event.on("core:tick", function(ev)
        says_in -= ev.dt
        if says_in > 0 then return end
        says_in = 2
        core.event.emit("ogre:stands", { state = state })
    end)
    local function save()
        if test then return end
        core.storage_set("state", state)
        if home then core.storage_set("home", `{home[1]},{home[2]},{home[3]}`) end
    end

    -- The floor under x, z near height y: the top of the first solid block with two free over it.
    local function floor_at(x: number, y: number, z: number): number
        local bx, bz = math.floor(x), math.floor(z)
        for yy = math.floor(y) + 2, math.floor(y) - 10, -1 do   -- up a step or two at most: not onto a tree
            local b = core.get_block(bx, yy, bz)
            if b == nil then return y end
            if core.node_solid(b) then
                local a = core.get_block(bx, yy + 1, bz)
                if a == nil or not core.node_solid(a) then return yy + 1 end
            end
        end
        return y
    end

    -- Up and down with the ground, not in jumps of a node.
    local function settle(dt: number)
        local d = floor_at(ox, oy, oz) - oy
        oy += math.clamp(d, -8 * dt, 5 * dt)
    end

    local function airborne(p: number): boolean
        local x, y, z = core.player_pos(p)
        if x == nil then return false end
        local under = core.get_block(math.floor(x), math.floor((y :: number) - 0.08), math.floor(z :: number))
        local under2 = core.get_block(math.floor(x), math.floor((y :: number) - 0.6), math.floor(z :: number))
        return under ~= nil and not core.node_solid(under) and under2 ~= nil and not core.node_solid(under2)
    end

    local function yaw_to(x: number, z: number): number
        return math.atan2(-(x - ox), -(z - oz))
    end

    local function near_players(r: number): { number }
        local out = {}
        for _, p in core.players() do
            local x, _, z = core.player_pos(p)
            if x ~= nil and (x - ox) ^ 2 + ((z :: number) - oz) ^ 2 < r * r then table.insert(out, p) end
        end
        return out
    end

    local function nearest(r: number): (number?, number, number)
        local best, bd, bx, bz = nil, r * r, 0.0, 0.0
        for _, p in core.players() do
            local x, _, z = core.player_pos(p)
            if x ~= nil then
                local d = (x - ox) ^ 2 + ((z :: number) - oz) ^ 2
                if d < bd then best, bd, bx, bz = p, d, x, z :: number end
            end
        end
        return best, bx, bz
    end

    local function to_near(text: string, r: number?)
        for _, p in near_players(r or FAR) do tell(p, text) end
    end
    local function notice_near(text: string, r: number?)
        for _, p in near_players(r or FAR) do core.notice(p, text) end
    end

    local function stop_music()
        if music ~= 0 then core.sound_loop_stop(music) end
        music = 0
    end

    local function play(name: string, song: string?)       -- `song`: in place of the dance's own music
        dance, dance_t0, beats_done = name, clock, 0
        going, paced = false, 0
        shown, beats_shown, roll_left = {}, 0, -1
        if ogre ~= 0 then core.ecs.clip(ogre, name) end
        stop_music()
        local d = DANCES[name]
        local tune = song or (d and d.music)
        if tune then
            music_range = if name == "idle" then 110 else 80
            music = core.sound_loop(tune, ox, oy + 5, oz, music_range, 1.0)
        end
        if d then to_near(`dance {name} {d.len}`) end
    end

    local function place()
        if ogre == 0 then return end
        core.ecs.set(ogre, "x", ox)
        core.ecs.set(ogre, "y", oy)
        core.ecs.set(ogre, "z", oz)
        core.ecs.set(ogre, "yaw", facing)
        if music ~= 0 then core.sound_loop_move(music, ox, oy + 5, oz) end
    end

    -- The dance-off under way: who, the round, when it started (or the rest after it), its keys, those taken, the points.
    type Duel = { p: number, n: number, rest: boolean, t0: number, keys: string, his: string, got: { [number]: boolean }, run: number, last: number,
                  mine: number, theirs: number, x: number, y: number, z: number }
    local duel: Duel? = nil
    local again: { [number]: number } = {}          -- player -> when he will take their challenge again
    local function let_go()                         -- the player who danced has their body back
        if duel == nil then return end
        core.player_clip(duel.p, "")
        core.player_factors(duel.p, 1, 1, 1, 1, "ogre:ballo")
        tell(duel.p, "ballo end")
        duel = nil
    end

    local function remove()
        let_go()
        stop_music()
        if ogre ~= 0 then core.ecs.kill(ogre) end
        ogre = 0
        fighting = false
        for p in told do tell(p, "hp -1 1") end
        told = {}
    end

    local function spawn(x: number, y: number, z: number)
        remove()
        ox, oy, oz = x, y, z
        felt_x, felt_z = math.huge, math.huge
        ogre = core.ecs.spawn(KIND, x, y, z) or 0
        if ogre == 0 then return end
        core.ecs.visible(ogre, true)
        core.ecs.model(ogre, MODEL)
        core.ecs.box(ogre, 3.0, 10.6)
        core.ecs.health(ogre, BIG)
        place()
        if state == "beaten" then
            play("seduto")
        elseif state == "forgiven" then
            play("lavoro")
        else
            play("idle")
        end
    end

    -- ------------------------------------------------------------ the fight

    local function start_fight()
        fighting, phase, round_at = true, 1, 1
        local n = math.max(1, #near_players(FAR))
        whole = math.floor(HP_BASE * (1 + HP_MORE * (n - 1)))
        hp = whole
        fighters, swift, struck, last_hitter = {}, {}, {}, nil
        notice_near(`{NAME} has seen you. Dance with him!`)
        notice_near("Keep off the red ground, or jump: without iron armour two blows are enough.")
        play(ROUNDS[1][1])
    end

    local function calm()
        -- Nobody left to dance with: back to dancing alone, healed.
        fighting = false
        hp = whole
        fixed = nil
        play("idle")
        for p in told do tell(p, "hp -1 1") end
        told = {}
    end

    -- An area he is about to strike, shown red on the ground to those near: a circle, or a lane to x2, z2; the blow
    -- in `lead` seconds, dangerous for `last` after that. `light`: a ring that only passes over it.
    local function danger(x: number, z: number, radius: number, lead: number, last: number, x2: number?, z2: number?, light: boolean?)
        to_near(string.format("zone %.1f %.1f %.1f %.1f %.2f %.2f %.1f %.1f %d", x, oy, z, radius, lead, last, x2 or x, z2 or z,
                              if light then 1 else 0))
    end

    -- How far he can go that way, of `len`, without leaving the ground within `limit` (squared) of his home.
    local function way_free(dx: number, dz: number, len: number, limit: number): number
        if home == nil then return len end
        local was = (ox - home[1]) ^ 2 + (oz - home[3]) ^ 2
        for d = 0.25, len, 0.25 do
            local now = (ox + dx * d - home[1]) ^ 2 + (oz + dz * d - home[3]) ^ 2
            if now >= limit and now >= was then return d - 0.25 end
            was = now
        end
        return len
    end

    local function next_dance()
        if fixed then
            play(fixed)
            return
        end
        if not fighting then
            play("idle")
            return
        end
        local r = ROUNDS[phase]
        round_at = round_at % #r + 1
        play(r[round_at])
        if dance == "breakdance" then danger(ox, oz, ROLL_R, 1.0, 3.0) end
    end

    -- An attack reaches player p: struck on the ground, a contrattempo in the air.
    local function attack(p: number, damage: number, push: number, fx: number, fz: number)
        if (struck[p] or -1) > clock - 1.0 then return end
        struck[p] = clock
        if airborne(p) then
            if not swift[p] then
                swift[p] = true
                core.notice(p, "Contrattempo! Your next blow is stronger.")
            end
            return
        end
        local hard = core.difficulty()
        core.damage(p, math.ceil(damage * (if hard == "easy" then 0.5 elseif hard == "hard" then 1.5 else 1)))
        swift[p] = nil
        if push > 0 then
            local x, _, z = core.player_pos(p)
            if x ~= nil then
                local dx, dz = x - fx, (z :: number) - fz
                local l = math.max(0.1, math.sqrt(dx * dx + dz * dz))
                core.player_launch(p, dx / l * push, 5.0, dz / l * push, 0.4)
            end
        end
    end

    -- ------------------------------------------------------------ the trees in his way

    local LOG: { [number]: number } = {}            -- a tree's log -> its wood in WOODS
    local LEAF: { [number]: number } = {}
    local EARTH: { [number]: boolean } = {}         -- what a tree stands on, or against
    local VINE = 0
    local known = false
    local function know()                           -- once every mod has its blocks
        known = true
        for i, w in WOODS do
            local log = core.node_id(if w == "oak" then "trees:trunk" else `woods:{w}_log`)
            local leaf = core.node_id(if w == "oak" then "trees:leaves" else `woods:{w}_leaves`)
            if log ~= 0 and leaf ~= 0 then LOG[log], LEAF[leaf] = i, i end
        end
        for _, n in { "core:grass", "core:dirt", "core:sand", "core:snow", "core:stone", "rocks:podzol", "rocks:red_sand",
                      "rocks:clay", "rocks:andesite", "rocks:diorite", "rocks:granite", "gravel:gravel" } do
            local id = core.node_id(n)
            if id ~= 0 then EARTH[id] = true end
        end
        VINE = core.node_id("plants:vine")
    end

    -- Trees on their way down: when each lands, the log it is of, and where every one of its logs comes to lie
    -- (x, the highest y it may stop at, z).
    local coming: { { at: number, log: number, x: number, y: number, z: number, lie: { { number } } } } = {}

    -- The log at x, y, z, if it is a tree's, goes over with the rest of its tree, away from him. A tree is a trunk
    -- three logs up from the earth with leaves about it and nothing built against it: a house's corner is logs too,
    -- and so is a trunk already lying there.
    local function topple(x: number, y: number, z: number, log: number): boolean
        local wood = LOG[log]
        while core.get_block(x, y - 1, z) == log do y -= 1 end
        if not EARTH[core.get_block(x, y - 1, z) or 0] then return false end
        local tall = 1
        while core.get_block(x, y + tall, z) == log do tall += 1 end
        if tall < 3 then return false end
        for up = 0, tall - 1 do
            for _, d in WAYS do
                local b = core.get_block(x + d[1], y + up, z + d[2])
                if b == nil then return false end
                if core.node_solid(b) and not LOG[b] and not LEAF[b] and not EARTH[b] then return false end
            end
        end
        -- Its logs: whatever touches the trunk, a corner too (an acacia leans, a dark oak is two by two).
        local logs: { { number } } = { { x, y, z } }
        local seen: { [string]: boolean } = { [`{x},{y},{z}`] = true }
        local i = 1
        while i <= #logs and #logs < 64 do
            local c = logs[i]
            for dx = -1, 1 do
                for dy = -1, 1 do
                    for dz = -1, 1 do
                        local nx, ny, nz = c[1] + dx, c[2] + dy, c[3] + dz
                        local key = `{nx},{ny},{nz}`
                        if not seen[key] and ny >= y and math.abs(nx - x) <= 3 and math.abs(nz - z) <= 3
                            and core.get_block(nx, ny, nz) == log then
                            seen[key] = true
                            table.insert(logs, { nx, ny, nz })
                        end
                    end
                end
            end
            i += 1
        end
        local leaves: { { number } }, vines: { { number } } = {}, {}
        for _, c in logs do
            for dx = -3, 3 do
                for dy = -1, 2 do
                    for dz = -3, 3 do
                        local nx, ny, nz = c[1] + dx, c[2] + dy, c[3] + dz
                        local key = `{nx},{ny},{nz}`
                        if not seen[key] then
                            seen[key] = true
                            local b = core.get_block(nx, ny, nz)
                            if b ~= nil and LEAF[b] == wood then
                                table.insert(leaves, { nx, ny, nz })
                            elseif b ~= nil and b ~= 0 and b == VINE then
                                table.insert(vines, { nx, ny, nz })
                            end
                        end
                    end
                end
            end
        end
        if #leaves < 4 then return false end

        -- Which way: from him to it, on one of the four ways the blocks lie.
        local ax, az = x + 0.5 - ox, z + 0.5 - oz
        local way = if math.abs(ax) > math.abs(az) then (if ax > 0 then 1 else 2) else (if az > 0 then 3 else 4)
        local d = WAYS[way]
        local edge = 0                              -- it turns over the far foot of its trunk
        for _, c in logs do
            if c[2] == y then edge = math.max(edge, (c[1] - x) * d[1] + (c[3] - z) * d[2]) end
        end
        -- To the players' machines, three letters a cube: across, up (from two under the foot) and across, the first
        -- small for a log. A leaf with leaves all round it is not seen; what does not fit one message is left out.
        local out = {}
        for n, list in { logs, leaves } do
            for _, c in list do
                local hidden = n == 2
                if hidden then
                    for _, e in { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } } do
                        if not LEAF[core.get_block(c[1] + e[1], c[2] + e[2], c[3] + e[3]) or 0] then hidden = false end
                    end
                end
                if not hidden and #out < 150 then
                    table.insert(out, string.char((if n == 1 then 97 else 65) + c[1] - x + 8, 65 + c[2] - y + 2,
                                                  65 + c[3] - z + 8))
                end
            end
        end
        to_near(`tree {wood} {x} {y} {z} {way} {edge} {table.concat(out)}`)

        local lie: { { number } } = {}
        for _, c in logs do
            local along = (c[1] - x) * d[1] + (c[3] - z) * d[2]
            local far = edge + 1 + c[2] - y
            table.insert(lie, { if d[1] ~= 0 then x + d[1] * far else c[1], y + math.max(0, edge - along),
                                if d[2] ~= 0 then z + d[2] * far else c[3] })
        end
        table.sort(lie, function(a: { number }, b: { number }) return a[2] < b[2] end)      -- the lowest first: the others lie on them
        for _, list in { logs, leaves, vines } do
            for _, c in list do core.set_block(c[1], c[2], c[3], 0) end
        end
        table.insert(coming, { at = clock + FALL, log = log, x = x, y = y, z = z, lie = lie })
        core.play_sound("ogre:rotola", x + 0.5, y + 2, z + 0.5)
        return true
    end

    -- A tree down: each of its logs on the ground under where it fell, or left as an item where there is no room for
    -- it or somebody stands there.
    local function landed(t)
        core.play_sound("ogre:crollo", t.x + 0.5, t.y + 1, t.z + 0.5)
        local item = core.item_id(core.node_name(t.log))
        for _, c in t.lie do
            local x, z = c[1], c[3]
            local at: number? = nil
            for y = c[2] + 3, c[2] - 8, -1 do
                local b, under = core.get_block(x, y, z), core.get_block(x, y - 1, z)
                if b == nil or under == nil then break end
                if core.node_solid(under) and not LEAF[under] then
                    if b == 0 or string.sub(core.node_name(b), 1, 7) == "plants:" then at = y end
                    break
                end
            end
            if at then
                for _, p in core.players() do
                    local px, py, pz = core.player_pos(p)
                    if px ~= nil and math.abs(px - x - 0.5) < 1 and math.abs((pz :: number) - z - 0.5) < 1
                        and (py :: number) > at - 2 and (py :: number) < at + 1 then
                        at = nil
                        break
                    end
                end
            end
            if at then
                core.set_block(x, at, z, t.log)
            else
                core.drop_item(x, c[2] + 1, z, item, 1)
            end
        end
        if LOG[t.log] == 1 and math.random() < 0.5 then
            local sapling = core.item_id("trees:sapling")
            if sapling ~= 0 then core.drop_item(t.x, t.y, t.z, sapling, 1) end
        end
    end

    -- Every tree whose trunk he touches: looked for again each half node he goes, three trees a tick at most.
    local function trees()
        if (ox - felt_x) ^ 2 + (oz - felt_z) ^ 2 < 0.25 then return end
        if not known then know() end
        local down = 0
        for x = math.floor(ox - 4), math.floor(ox + 4) do
            for z = math.floor(oz - 4), math.floor(oz + 4) do
                if (x + 0.5 - ox) ^ 2 + (z + 0.5 - oz) ^ 2 < 4.2 * 4.2 then
                    for y = math.floor(oy) - 2, math.floor(oy) + 4 do
                        local b = core.get_block(x, y, z)
                        if b ~= nil and LOG[b] then
                            if topple(x, y, z, b) then down += 1 end
                            break
                        end
                    end
                    if down >= 3 then return end
                end
            end
        end
        felt_x, felt_z = ox, oz
    end

    -- The roll goes through what is left of the houses: a corridor 3 wide and 5 high is knocked down where he
    -- passes, but nothing a player keeps (a chest, a bed, a table) and only round his home.
    local function smash(x: number, z: number)
        if home == nil or (x - home[1]) ^ 2 + (z - home[3]) ^ 2 > 60 * 60 then return end
        local broke = 0
        for dx = -1, 1 do
            for dz = -1, 1 do
                for dy = 0, 4 do
                    local bx, by, bz = math.floor(x) + dx, math.floor(oy) + dy, math.floor(z) + dz
                    local b = core.get_block(bx, by, bz)
                    if b ~= nil and b ~= 0 and core.node_solid(b) then
                        local n = core.node_name(b)
                        if not string.find(n, "chest") and not string.find(n, "bed") and not string.find(n, "table")
                            and not string.find(n, "furnace") and not string.find(n, "door") then
                            core.set_block(bx, by, bz, 0)
                            broke += 1
                        end
                    end
                end
            end
        end
        if broke > 3 then core.play_sound("ogre:crollo", x, oy + 2, z) end
    end

    -- Strong beat n is LEAD away: the area it will fall on is shown, where he will be by then.
    local function show_beat(n: number, t: number, lead: number)
        if not fighting or (dance == "valzer" and n % 2 == 1) then return end
        local go = 0.0
        local dx, dz = -math.sin(facing), -math.cos(facing)
        if dance == "breakdance" then
            dx, dz = roll_dx, roll_dz
            go = math.clamp(ROLL_SPEED * (t + lead - math.max(t, 4.0)), 0, math.max(0, roll_left))
        elseif going then
            go = way_free(dx, dz, (PACE[dance] or 0) * lead, LEASH * LEASH)
        end
        local x, z = ox + dx * go, oz + dz * go
        shown[n] = { x, oy, z }
        if dance == "valzer" then
            danger(x, z, SWEEP_R, lead, 0.25)
        else
            local reach = if dance == "tarantella" then WAVE_REACH else SMALL_REACH
            danger(x, z, reach, lead, reach / WAVE_SPEED, nil, nil, true)
        end
    end

    local function strong_beat(n: number)
        if not fighting then return end
        local at = shown[n] or { ox, oy, oz }
        shown[n] = nil
        local ox, oy, oz = at[1], at[2], at[3]
        if dance == "valzer" then
            if n % 2 == 1 then return end      -- every other bar: a valzer is slow, and its first has no warning
            core.play_sound("ogre:spazzata", ox, oy + 5, oz)
            to_near(string.format("sweep %.1f %.1f %.1f", ox, oy, oz))
            for _, p in core.players() do
                local x, y, z = core.player_pos(p)
                if x ~= nil and (x - ox) ^ 2 + ((z :: number) - oz) ^ 2 < SWEEP_R * SWEEP_R
                    and (y :: number) > oy - 3 and (y :: number) < oy + 9 then
                    attack(p, HURTS.sweep, 9, ox, oz)
                end
            end
        elseif dance == "tarantella" or dance == "breakdance" then
            local reach = if dance == "tarantella" then WAVE_REACH else SMALL_REACH
            core.play_sound("ogre:pestone", ox, oy, oz)
            core.play_sound("ogre:onda", ox, oy, oz)
            table.insert(waves, { ox, oy, oz, clock, reach })
            passed[#waves] = {}
            to_near(string.format("wave %.1f %.1f %.1f %.1f", ox, oy, oz, reach))
        end
    end

    local function beaten()
        fighting = false
        state = "beaten"
        fixed = nil
        stop_music()
        core.ecs.clip(ogre, "resa")
        dance, dance_t0 = "resa", clock
        sat_until = clock + 4.0
        core.play_sound("ogre:sospiro", ox, oy + 6, oz)
        for p in told do tell(p, "hp -1 1") end
        told = {}
        to_near("dance resa 4")
        notice_near(`{NAME} stops dancing. He sits down among the rubble.`)
        save()
    end

    local CHOICE = table.concat({
        "# L'Orco Tarantolone",
        "He sits among the rubble, takes the bell off his head and holds it out to you.",
        "",
        "> \"I could not stop. The music would not let me stop. I am sorry for your village.\"",
        "",
        "[Forgive him: he will help rebuild the village](act:forgive)",
        "[Send him away](act:banish)",
    }, "\n")

    local function offer(p: number)
        core.page_show(p, "ogre", CHOICE)
    end

    local function decide(p: number, forgive: boolean)
        if state ~= "beaten" then return end
        core.give_item(p, "ogre:campana", 1)
        state = if forgive then "forgiven" else "gone"
        save()
        local keys = {}
        for q in fighters do table.insert(keys, core.player_key(q)) end
        core.event.emit("ogre:beaten", { player = p, forgiven = forgive, x = ox, y = oy, z = oz,
                                         council = table.concat(keys, ";") })
        if forgive then
            notice_near(`{NAME} gets up, smiling. He will help rebuild the village.`)
            core.play_sound("ogre:risata", ox, oy + 6, oz)
            play("lavoro")
        else
            notice_near(`{NAME} gets up and walks away, without the bell. He does not look back.`)
            play("walk")
            sat_until = clock + 14.0
        end
        core.page_show(p, "ogre", if forgive
            then "# L'Orco Tarantolone\nHe gives you the bell, the village's: the hall will want it back once it is rebuilt.\n\n> \"Thank you. I can carry beams.\""
            else "# L'Orco Tarantolone\nHe gives you the bell, the village's, and goes.")
    end

    -- Blows: core:hit says whose and how strong; the rest (arrows, blasts) is read off the engine's health.
    core.event.on("core:hit", function(ev)
        if ogre == 0 or ev.target ~= ogre then return end
        local p = ev.player :: number
        local d = ev.damage :: number
        hit_seen += d
        if duel then return end
        -- The engine's arm is as long for him as for a block, and measured from the box round his spread arms.
        local hx, _, hz = core.player_pos(p)
        if hx == nil or (hx - ox) ^ 2 + ((hz :: number) - oz) ^ 2 > BLADE * BLADE then return end
        if not fighting then
            if state == "wild" and not fixed then start_fight() end
            return
        end
        fighters[p] = true
        last_hitter = p
        local k = if dance == "inchino" then 2.0 elseif clock < stunned_until then 1.5 else 0.4
        if swift[p] then
            k *= 1.5
            swift[p] = nil
        end
        hp -= d * k
        if math.random() < 0.3 then core.play_sound("ogre:ahi", ox, oy + 7, oz) end
        -- A blow from the air reaches the bell.
        if airborne(p) and clock >= bell_ready and dance ~= "inchino" then
            stunned_until, bell_ready = clock + 2.0, clock + 10.0
            core.play_sound("ogre:campana", ox, oy + 9.2, oz)
            to_near(string.format("stun %.1f %.1f %.1f", ox, oy + 9.2, oz))
            core.notice(p, "You rang his bell!")
            play("stordito")
        end
    end)

    -- An arrow at the bell: whoever holds a bow and looks at it when he is struck by something that is not a blow.
    local function arrow_struck(d: number)
        local by = oy + 9.2
        for _, p in near_players(FAR) do
            if string.find(core.held_item(p), "bow") then
                local x, y, z = core.player_pos(p)
                local lx, ly, lz = core.player_look(p)
                if x ~= nil and lx ~= nil then
                    local ex, ey, ez = x, (y :: number) + 1.6, z :: number
                    local vx, vy, vz = ox - ex, by - ey, oz - ez
                    local t = vx * lx + vy * (ly :: number) + vz * (lz :: number)
                    if t > 0 then
                        local cx, cy, cz = ex + lx * t, ey + (ly :: number) * t, ez + (lz :: number) * t
                        if (cx - ox) ^ 2 + (cy - by) ^ 2 + (cz - oz) ^ 2 < 2.2 * 2.2 then
                            fighters[p] = true
                            last_hitter = p
                            if clock >= bell_ready and dance ~= "inchino" then
                                stunned_until, bell_ready = clock + 2.0, clock + 10.0
                                core.play_sound("ogre:campana", ox, by, oz)
                                to_near(string.format("stun %.1f %.1f %.1f", ox, by, oz))
                                core.notice(p, "You rang his bell!")
                                play("stordito")
                            end
                            return
                        end
                    end
                end
            end
        end
    end

    -- ------------------------------------------------------------ the dance-off

    -- Whose sound delay it is, in the storage.
    local function who(p: number): string
        local k = core.player_key(p)
        return string.sub(if k ~= "" then k else "name:" .. string.lower(core.player_name(p)), 1, 48)
    end

    local function next_round(d: Duel)
        d.n += 1
        d.rest, d.t0, d.got, d.run, d.last = false, clock, {}, 0, 0
        d.keys, d.his = ballo.chart(d.n, core.difficulty(), function() return math.random() end)
        local r = ballo.ROUNDS[d.n]
        play(r.dance, r.song)
        core.player_clip(d.p, r.clip, ox - d.x, oz - d.z)
        tell(d.p, string.format("ballo round %d %d %d %.1f %.1f %.1f %.1f %.1f %.1f %s %s", d.n, d.mine, d.theirs, ox, oy, oz,
                                d.x, d.y, d.z, d.keys, d.his))
    end

    local function challenge(p: number)
        if ogre == 0 or duel or not fighting or state ~= "wild" then return end
        local x, y, z = core.player_pos(p)
        if x == nil then return end
        local dx, dz = x - ox, (z :: number) - oz
        local l = math.sqrt(dx * dx + dz * dz)
        if l > NEAR then
            core.notice(p, "Come nearer to challenge him.")
            return
        end
        if (again[p] or 0) > clock then
            core.notice(p, "He is still laughing. Fight on, and challenge him again in a while.")
            return
        end
        if l < 0.1 then dx, dz, l = 0, 1, 1 end
        -- Before him, and not between his feet: ten nodes off if there is room there.
        local px, py, pz = x, y :: number, z :: number
        if l < 10 then
            local tx, tz = ox + dx / l * 10, oz + dz / l * 10
            local ty = floor_at(tx, oy, tz)
            local a, b = core.get_block(math.floor(tx), ty, math.floor(tz)), core.get_block(math.floor(tx), ty + 1, math.floor(tz))
            if a and b and not core.node_solid(a) and not core.node_solid(b) and math.abs(ty - oy) < 4 then px, py, pz = tx, ty, tz end
        end
        core.player_place(p, px, py, pz, ox - px, 0, oz - pz)
        core.player_factors(p, 1, 1, 0, 1, "ogre:ballo")
        facing = yaw_to(px, pz)
        waves, passed, swift[p], fighters[p] = {}, {}, nil, true
        place()
        notice_near(`{NAME} takes the challenge: dance-off!`)
        core.play_sound("ogre:risata", ox, oy + 6, oz)
        local d: Duel = { p = p, n = 0, rest = false, t0 = 0, keys = "", his = "", got = {}, run = 0, last = 0, mine = 0, theirs = 0, x = px, y = py, z = pz }
        duel = d
        local late = core.storage_get("delay " .. who(p))
        if late ~= "" then tell(p, "ballo delay " .. late) end
        next_round(d)
    end

    -- Won, he sits down as beaten; lost or left, the fight goes on, after a moment to get ready.
    local function settle_duel(won: boolean)
        local d = duel :: Duel
        let_go()
        if won then
            last_hitter = d.p
            beaten()
            return
        end
        again[d.p] = clock + 20
        struck[d.p] = clock + 2
        notice_near(`{NAME} laughs: the fight goes on.`)
        core.play_sound("ogre:risata", ox, oy + 6, oz)
        round_at = 1
        play(ROUNDS[phase][1])
    end

    local function duel_step(d: Duel)
        local x, _, z = core.player_pos(d.p)
        if x == nil or (x - d.x) ^ 2 + ((z :: number) - d.z) ^ 2 > 25 then       -- gone, or carried off
            settle_duel(false)
            return
        end
        local t = clock - d.t0
        if d.rest then
            if t < ballo.REST then return end
            if d.n < #ballo.ROUNDS then next_round(d) else settle_duel(d.mine > d.theirs) end
        elseif t >= ballo.ROUNDS[d.n].len + 0.5 then            -- the last key's word may still be on its way
            d.theirs += ballo.points(d.his)
            d.rest, d.t0 = true, clock
            local won = d.mine > d.theirs
            play(if d.n == #ballo.ROUNDS and not won then "festa" else "inchino")
            core.player_clip(d.p, if won then "podium_wave" else "", ox - d.x, oz - d.z)
            tell(d.p, `ballo rest {d.n} {d.mine} {d.theirs}`)
        end
    end

    -- What a player's machine says: it judges its own keys, as the music is heard there and not here; here it is seen
    -- that each is a key of this round, taken once, and about now.
    said = function(p: number, text: string)
        local w = string.split(text, " ")
        if w[1] ~= "ballo" then return end
        local d = duel
        if w[2] == "ask" then
            if d and d.p == p then settle_duel(false) else challenge(p) end
        elseif w[2] == "delay" and d and d.p == p then
            core.storage_set("delay " .. who(p), tostring(math.floor(math.clamp(tonumber(w[3]) or 0, 0, ballo.LATEST * 1000))))
        elseif d and d.p == p and not d.rest then
            if w[2] == "wrong" then
                d.mine = math.max(0, d.mine - ballo.WRONG)
                d.run = 0
            elseif w[2] == "hit" and tonumber(w[3]) == d.n then
                local i, q = tonumber(w[4]) or 0, tonumber(w[5]) or 0
                local key = if i >= 1 and i <= #d.keys and i % 1 == 0 then string.sub(d.keys, i, i) else "."
                if key ~= "." and not d.got[i] and (q == 1 or q == 2)
                    and math.abs(clock - d.t0 - (i - 1) * ballo.ROUNDS[d.n].slot) < 1.0 then
                    d.got[i] = true
                    d.run, d.last = ballo.row(d.keys, d.run, d.last, i), math.max(d.last, i)
                    d.mine += ballo.POINTS[q] + ballo.bonus(d.run)
                end
            end
        end
    end
    core.event.on("core:net_message", function(ev) said(ev.player :: number, ev.text :: string) end)
    core.event.on("core:died", function(ev)
        if duel and duel.p == ev.player then settle_duel(false) end
    end)

    local function step(dt: number)
        if duel then
            hit_seen = 0
            core.ecs.health(ogre, BIG)
            duel_step(duel)
            return
        end
        -- What struck him since the last tick.
        local h = core.ecs.health(ogre) or BIG
        local raw = BIG - h
        if raw > hit_seen + 0.01 then
            local other = raw - hit_seen
            if not fighting and state == "wild" and not fixed then start_fight() end
            if fighting then
                local k = if dance == "inchino" then 2.0 elseif clock < stunned_until then 1.5 else 0.6
                hp -= other * k
                arrow_struck(other)
            end
        end
        hit_seen = 0
        core.ecs.health(ogre, BIG)
        trees()

        local t = clock - dance_t0
        local d = DANCES[dance]

        if state == "beaten" then
            if dance == "resa" and clock >= sat_until then
                play("seduto")
                if last_hitter then offer(last_hitter) end
            end
            return
        elseif state == "gone" then
            -- Walking off; gone from sight after a while.
            facing = math.atan2(-(ox - (home and home[1] or ox) + 0.001), -(oz - (home and home[3] or oz) + 1))
            ox += -math.sin(facing) * WALK * dt
            oz += -math.cos(facing) * WALK * dt
            settle(dt)
            place()
            if clock >= sat_until then remove() end
            return
        elseif state == "forgiven" then
            -- The village's labourer by day; at dusk he leads the feast.
            local tod = core.time_of_day()
            local want = if tod > 0.72 and tod < 0.85 then "festa" else "lavoro"
            if dance ~= want then
                play(want)
                if want == "festa" then
                    stop_music()
                    music_range = 60
                    music = core.sound_loop("ogre:festa", ox, oy + 5, oz, music_range, 0.8)
                end
            end
            return
        end

        -- Wild: wake to fight, or give up with nobody near.
        if not fighting and not fixed then
            if #near_players(NEAR) > 0 then start_fight() end
        end
        if fighting then
            for _, p in near_players(FAR) do fighters[p] = true end
            if #near_players(FAR) == 0 then
                if alone_since == 0 then alone_since = clock end
                if clock - alone_since > GIVE_UP then
                    alone_since = 0
                    calm()
                    return
                end
            else
                alone_since = 0
            end
            if hp <= 0 then
                beaten()
                return
            end
            local want = if hp < whole / 3 then 3 elseif hp < whole * 2 / 3 then 2 else 1
            if want > phase and (dance == "inchino" or dance == "stordito") then
                phase = want
                round_at = 0
                notice_near(`{NAME} changes dance: {PHASE_NAMES[phase]}!`)
                core.play_sound("ogre:risata", ox, oy + 6, oz)
            end
        end

        -- The strong beats of this dance.
        if d and #d.strong > 0 then
            local n = 0
            local cycles = math.floor(t / d.clip_len)
            for c = 0, cycles do
                for _, s in d.strong do
                    if c * d.clip_len + s <= t then n += 1 end
                end
            end
            while beats_done < n do
                beats_done += 1
                strong_beat(beats_done)
            end
            local k = 0
            for c = 0, math.floor((t + LEAD) / d.clip_len) do
                for _, s in d.strong do
                    local at = c * d.clip_len + s
                    if at <= t + LEAD and at < d.len then
                        k += 1
                        if k > beats_shown then
                            beats_shown = k
                            if at > t then show_beat(k, t, at - t) end
                        end
                    end
                end
            end
        end

        -- Where he goes: after the nearest player, round his home, a step to every beat of the valzer and the
        -- tarantella; the break dance's roll in its second half, straight on through whatever is in the way.
        if fighting then
            local p, px, pz = nearest(FAR)
            -- Past his leash (the roll took him there) he dances back towards his square first.
            if home and (ox - home[1]) ^ 2 + (oz - home[3]) ^ 2 > LEASH * LEASH then px, pz = home[1], home[3] end
            local off = (yaw_to(px, pz) - facing + math.pi) % (2 * math.pi) - math.pi
            local pace = PACE[dance]
            if dance == "breakdance" and roll_left < 0 and t >= ROLL_AIM then
                -- He settles where he will roll, and it is shown: from here on he does not change his mind.
                local dx, dz = px - ox, pz - oz
                local l = math.max(0.1, math.sqrt(dx * dx + dz * dz))
                roll_dx, roll_dz = dx / l, dz / l
                roll_left = way_free(roll_dx, roll_dz, ROLL_SPEED * 3.5, LEASH * LEASH * 1.5)
                danger(ox, oz, ROLL_R, 4.0 - t, 3.5, ox + roll_dx * roll_left, oz + roll_dz * roll_left)
            end
            if dance == "breakdance" and t >= 4.0 and t < 7.5 then
                local go = math.min(ROLL_SPEED * dt, roll_left)
                if go > 0 then
                    ox, oz, roll_left = ox + roll_dx * go, oz + roll_dz * go, roll_left - go
                    smash(ox + roll_dx * 3, oz + roll_dz * 3)
                end
                for _, q in near_players(ROLL_R) do attack(q, HURTS.roll, 12, ox, oz) end
                if math.floor(t * 2) ~= math.floor((t - dt) * 2) then core.play_sound("ogre:rotola", ox, oy, oz) end
            elseif dance == "breakdance" and t >= 1.0 and t < 4.0 then
                for _, q in near_players(ROLL_R) do attack(q, HURTS.spin, 10, ox, oz) end
            elseif p and pace then
                -- He goes, or dances where he is, for whole turns and bars: the two are clips of their own, and his
                -- feet stay on the ground in both only if he goes the way he faces.
                local every = PACE_EVERY[dance]
                if t >= paced * every then
                    paced += 1
                    local go = math.abs(off) < 0.3 and (px - ox) ^ 2 + (pz - oz) ^ 2 > (7 + pace * every / 2) ^ 2
                    if go ~= going then
                        going = go
                        core.ecs.clip(ogre, if go then dance .. "_passi" else dance)
                    end
                    if go then
                        local dx, dz = -math.sin(facing), -math.cos(facing)
                        local far = way_free(dx, dz, pace * every, LEASH * LEASH)
                        danger(ox, oz, TREAD_R, 0.8, every - 0.8, ox + dx * far, oz + dz * far)
                    end
                end
                if going then
                    local nx, nz = ox - math.sin(facing) * pace * dt, oz - math.cos(facing) * pace * dt
                    local was = if home then (ox - home[1]) ^ 2 + (oz - home[3]) ^ 2 else 0
                    local now = if home then (nx - home[1]) ^ 2 + (nz - home[3]) ^ 2 else 0
                    if home == nil or now < LEASH * LEASH or now < was then ox, oz = nx, nz end
                    if t - (paced - 1) * every >= 0.8 then
                        for _, q in near_players(TREAD_R) do attack(q, HURTS.tread, 8, ox, oz) end
                    end
                end
            end
            if dance == "breakdance" then
                if t >= 4.0 then facing = math.atan2(-roll_dx, -roll_dz) end
            elseif p and not going then                 -- while he goes he keeps to the lane he has shown
                local most = 1.5 * dt
                facing += math.clamp(off, -most, most)
            end
            settle(dt)
            place()
        end

        -- The rings on their way: whoever they pass with their feet on the ground.
        local left = {}
        local lpassed = {}
        for i, w in waves do
            local r = (clock - w[4]) * WAVE_SPEED
            if r <= w[5] then
                for _, p in near_players(FAR) do
                    local x, y, z = core.player_pos(p)
                    local seen = passed[i]
                    if x ~= nil and not seen[p] then
                        local dd = math.sqrt((x - w[1]) ^ 2 + ((z :: number) - w[3]) ^ 2)
                        if math.abs(dd - r) < WAVE_BAND and math.abs((y :: number) - w[2]) < 4 then
                            seen[p] = true
                            attack(p, HURTS.wave, 6, w[1], w[3])
                        end
                    end
                end
                table.insert(left, w)
                table.insert(lpassed, passed[i])
            end
        end
        waves = left
        passed = {}
        for i, s in lpassed do passed[i] = s end

        -- The health bar to those near, four times a second.
        if fighting and math.floor(clock * 4) ~= math.floor((clock - dt) * 4) then
            local line = `hp {math.max(0, math.ceil(hp))} {whole} {phase}`
            local near: { [number]: boolean } = {}
            for _, p in near_players(FAR) do
                near[p] = true
                if told[p] ~= line then
                    if told[p] == nil then tell(p, `dance {dance} {d and d.len or 4} {t}`) end
                    told[p] = line
                    tell(p, line)
                end
            end
            for p in told do
                if not near[p] then
                    tell(p, "hp -1 1")
                    told[p] = nil
                end
            end
        end

        -- A dance over: the next.
        if d and t >= d.len then next_dance() end
    end

    -- ------------------------------------------------------------ where he lives

    local function wake_at_home()
        if home == nil or ogre ~= 0 or state == "gone" then return end
        if not core.loaded(home[1], home[2], home[3]) then return end
        -- Somebody within hearing: he is there, dancing (they hear the drums before they see him).
        for _, p in core.players() do
            local x, _, z = core.player_pos(p)
            if x ~= nil and (x - home[1]) ^ 2 + ((z :: number) - home[3]) ^ 2 < 140 * 140 then
                spawn(home[1], floor_at(home[1], home[2], home[3]), home[3])
                return
            end
        end
    end

    -- Where he lives: the square of Borgo Campana, once mods/villages has chosen it.
    core.event.on("villages:borgo", function(ev)
        if home ~= nil then return end
        home = { ev.x :: number, ev.y :: number, ev.z :: number }
        test = false
        save()
        core.log(`ogre: his home is Borgo Campana's square, {ev.x} {ev.y} {ev.z}`)
    end)

    local every = 0.0
    local hush = 0.0
    core.event.on("core:tick", function(ev)
        local dt = ev.dt :: number
        clock += dt
        for i = #coming, 1, -1 do
            if clock >= coming[i].at then
                local tree = coming[i]
                table.remove(coming, i)
                landed(tree)
            end
        end
        -- His music over the land's: mods/music fades its tune near him.
        hush += dt
        if music ~= 0 and hush >= 1 then
            hush = 0
            core.event.emit("music:quiet", { key = "ogre", x = ox, y = oy + 5, z = oz, range = music_range })
        end
        if ogre ~= 0 then
            step(dt)
        else
            every += dt
            if every > 2 then
                every = 0
                wake_at_home()
            end
        end
        -- Far from everybody and not in a fight: he is put away until somebody comes back.
        if ogre ~= 0 and not fighting and not test and state ~= "gone" and math.floor(clock) ~= math.floor(clock - dt)
            and math.floor(clock) % 5 == 0 and #near_players(170) == 0 then
            remove()
        end
    end)

    core.event.on("core:page_action", function(ev)
        local p = ev.player :: number
        if state ~= "beaten" then return end
        local x, _, z = core.player_pos(p)
        if x == nil or (x - ox) ^ 2 + ((z :: number) - oz) ^ 2 > 40 * 40 then return end
        if ev.id == "forgive" then decide(p, true) elseif ev.id == "banish" then decide(p, false) end
    end)

    -- A player who comes back to him sitting there is asked again.
    core.event.on("core:page_open", function(ev)
        if state == "beaten" then offer(ev.player :: number) end
    end)

    -- His statuette calls him to fight where it is used (creative, /give): a test of him, nothing kept.
    core.event.on("core:used", -10, function(ev)   -- before mods/statuettes, which would look for a creature
        if ev.cancel or ev.held ~= "ogre:statuette_ogre" then return end
        ev.cancel = true
        if core.take_item(ev.player, ev.held, 1) ~= 1 then return end
        test, fixed = true, nil
        local keep = state
        state = "wild"
        spawn(ev.x + 0.5, ev.y + 1, ev.z + 0.5)
        state = keep
        if ogre ~= 0 then
            state = "wild"
            start_fight()
        end
    end)

    local function command(p: number, what: string)
        if what == "fase2" or what == "fase3" then
            -- His health down to that phase's: the dance changes at his next bow.
            if ogre ~= 0 and state == "wild" then
                if not fighting then start_fight() end
                hp = whole * (if what == "fase2" then 0.6 else 0.3)
            end
            return
        end
        if what == "ballo" then
            if duel then return end
            -- In one word: with no ogre near to challenge, wild and fighting, one comes before them first, as with "lotta".
            local x, _, z = core.player_pos(p)
            if x == nil then return end
            if ogre == 0 or state ~= "wild" or (x - ox) ^ 2 + ((z :: number) - oz) ^ 2 > NEAR * NEAR then
                remove()
                state = "wild"
                command(p, "lotta")
            elseif not fighting then
                fixed = nil
                start_fight()
            end
            again[p] = nil
            challenge(p)
            return
        end
        if what == "perdona" or what == "caccia" then
            -- As the page's two links: for a test that cannot click (ogre:test).
            if state == "beaten" then decide(p, what == "perdona") end
            return
        end
        if what == "via" then
            remove()
            core.chat(p, "The ogre dances away.")
            return
        end
        if what == "casa" then
            if home then
                core.chat(p, `Borgo Campana: {home[1]} {home[2]} {home[3]}, the ogre is {state}.`)
            else
                core.chat(p, "Borgo Campana is not known yet.")
            end
            return
        end
        if what == "nuovo" then
            -- Back to the start: wild again at his home (for a test of the whole story).
            state = "wild"
            test = false
            save()
            remove()
            core.chat(p, "The ogre is wild again.")
            return
        end
        if ogre == 0 or what == "" or what == "lotta" then
            local px, py, pz = core.player_pos(p)
            if px == nil then return end
            local lx, _, lz = core.player_look(p)
            lx, lz = lx or 0, lz or -1
            local n = math.sqrt(lx * lx + lz * lz)
            if n < .01 then lx, lz, n = 0, -1, 1 end
            test = true
            local keep = state
            state = if what == "resa" then "wild" else keep
            if state ~= "wild" and state ~= "forgiven" then state = "wild" end
            spawn(px + lx / n * 16, floor_at(px + lx / n * 16, py, pz + lz / n * 16), pz + lz / n * 16)
            if ogre == 0 then
                core.chat(p, "The ogre did not show up.")
                return
            end
            facing = yaw_to(px, pz :: number)
            place()
        end
        if what == "lotta" then
            fixed = nil
            start_fight()
            core.chat(p, "The ogre fights: valzer, then tarantella, then break dance.")
        elseif what == "resa" then
            if not fighting then start_fight() end
            hp = 0
        elseif DANCES[what] or string.find(what, "_passi$") or what == "walk" or what == "run" or what == "seduto" or what == "lavoro"
            or what == "festa" or what == "death" then
            fixed = what
            fighting = false
            play(what)
            core.chat(p, `The ogre dances: {what}.`)
        else
            fixed = nil
            core.chat(p, "The ogre dances alone, as on his square.")
        end
    end

    core.event.on("core:command", function(ev)
        if ev.name ~= "orco" then return end
        command(ev.player :: number, string.lower(string.match(ev.args or "", "%S+") or ""))
    end)

    -- The same for a test's rig mod (tools/borgo_shot.sh): what /orco does, for that player.
    core.event.define("ogre:test", { fields = { player = "number", what = "string" }, cancellable = false })
    core.event.on("ogre:test", function(ev)
        command(ev.player :: number, ev.what :: string)
    end)
end

-- ------------------------------------------------------------ what a player sees

if drawing then
    local hp, whole, phase = -1, 1, 1
    local clock = 0.0
    local dance, dance_t0, dance_len = "", 0.0, 0.0
    local waves: { { number } } = {}      -- x, y, z, t0, reach
    local sweeps: { { number } } = {}     -- x, y, z, t0
    local stuns: { { number } } = {}      -- x, y, z, t0
    -- The ground he is about to strike: when it was shown, how long until the blow and after it, and its strips
    -- (middle x, top, middle z, length along x).
    local zones: { { t0: number, lead: number, last: number, light: boolean, strips: { { number } } } } = {}
    local function strips_of(x: number, y: number, z: number, r: number, x2: number, z2: number): { { number } }
        local out: { { number } } = {}
        local dx, dz = x2 - x, z2 - z
        local l2 = math.max(1e-6, dx * dx + dz * dz)
        for bz = math.floor(math.min(z, z2) - r), math.floor(math.max(z, z2) + r) do
            local from, top = 0, nil :: number?
            local last = math.floor(math.max(x, x2) + r) + 1
            for bx = math.floor(math.min(x, x2) - r), last do
                local px, pz = bx + 0.5 - x, bz + 0.5 - z
                local k = math.clamp((px * dx + pz * dz) / l2, 0, 1)
                local floor: number? = nil
                if bx < last and (px - dx * k) ^ 2 + (pz - dz * k) ^ 2 <= r * r then
                    for yy = math.floor(y) + 3, math.floor(y) - 5, -1 do
                        local b = core.get_block(bx, yy, bz)
                        if b ~= nil and core.node_solid(b) then
                            floor = yy + 1
                            break
                        end
                    end
                end
                if floor ~= top then
                    if top ~= nil then table.insert(out, { (from + bx) / 2, top, bz + 0.5, bx - from }) end
                    from, top = bx, floor
                end
            end
        end
        return out
    end
    -- Trees coming down: the foot of the trunk, which of WAYS, the edge it turns over, and its cubes (from the foot).
    local falling: { { t0: number, gone: boolean, x: number, y: number, z: number, way: number, edge: number, log: number, leaf: number,
                       cubes: { { number } } } } = {}

    local function say(text: string)
        if serving then said(1, text) else core.net.send(0, text) end
    end
    local ballo_heard, ballo_tick, ballo_input, dancing = ballo.screen(say)
    core.register_key("ogre:ballo", "G", "Challenge the ogre to a dance")
    core.event.on("core:input", function(ev)
        if ev.action == "key_ogre:ballo" then
            if hp >= 0 or dancing() then say("ballo ask") end
        elseif dancing() then
            local a = ev.action
            if a == "mouse_left" or a == "mouse_right" or a == "key_1" or a == "key_2" then ev.cancel = true end
            ballo_input(ev.action :: string)
        end
    end)

    heard = function(text: string)
        local w = string.split(text, " ")
        if w[1] == "ballo" then
            ballo_heard(w)
        elseif w[1] == "hp" then
            hp, whole, phase = tonumber(w[2]) or -1, math.max(1, tonumber(w[3]) or 1), tonumber(w[4]) or 1
            if hp < 0 then zones = {} end
        elseif w[1] == "dance" then
            dance, dance_len = w[2] or "", tonumber(w[3]) or 0
            dance_t0 = clock - (tonumber(w[4]) or 0)
            local on = {}                                   -- what he was about to do he does no more
            for _, v in zones do
                if v.light and clock >= v.t0 + v.lead then table.insert(on, v) end      -- a ring on its way goes on
            end
            zones = on
        elseif w[1] == "zone" then
            local x, y, z = tonumber(w[2]) or 0, tonumber(w[3]) or 0, tonumber(w[4]) or 0
            table.insert(zones, { t0 = clock, lead = math.max(0.1, tonumber(w[6]) or 1), last = tonumber(w[7]) or 0, light = w[10] == "1",
                                  strips = strips_of(x, y, z, math.min(30, tonumber(w[5]) or 1), tonumber(w[8]) or x, tonumber(w[9]) or z) })
        elseif w[1] == "wave" then
            table.insert(waves, { tonumber(w[2]) or 0, tonumber(w[3]) or 0, tonumber(w[4]) or 0, clock,
                                  tonumber(w[5]) or WAVE_REACH })
        elseif w[1] == "sweep" then
            table.insert(sweeps, { tonumber(w[2]) or 0, tonumber(w[3]) or 0, tonumber(w[4]) or 0, clock })
        elseif w[1] == "tree" and w[8] then
            local wood = WOODS[tonumber(w[2]) or 0]
            local way = tonumber(w[6]) or 0
            if wood == nil or WAYS[way] == nil then return end
            local cubes: { { number } } = {}
            for i = 1, #w[8] - 2, 3 do
                local a, b, c = string.byte(w[8], i, i + 2)
                local log = a >= 97
                table.insert(cubes, { a - (if log then 97 else 65) - 8, b - 67, c - 73, if log then 1 else 0 })
            end
            table.insert(falling, { t0 = clock, gone = false, x = tonumber(w[3]) or 0.0, y = tonumber(w[4]) or 0.0,
                                    z = tonumber(w[5]) or 0.0, way = way, edge = tonumber(w[7]) or 0.0,
                                    log = core.model_id(`ogre:{wood}_log`) :: number,
                                    leaf = core.model_id(`ogre:{wood}_leaves`) :: number, cubes = cubes })
        elseif w[1] == "stun" then
            table.insert(stuns, { tonumber(w[2]) or 0, tonumber(w[3]) or 0, tonumber(w[4]) or 0, clock })
        end
    end
    if not serving then
        core.event.on("core:net_message", function(ev) heard(ev.text :: string) end)
    end
    core.event.on("core:tick", function(ev)
        clock += ev.dt :: number
        ballo_tick(ev.dt :: number)
        -- The word that a tree falls may come before its blocks are gone here (a chunk on its way holds them back, half
        -- a second at most): until then it stands, or there would be two of it.
        for _, f in falling do
            if not f.gone then
                f.gone = core.get_block(f.x, f.y, f.z) == 0 or clock - f.t0 > 0.7
                if f.gone then f.t0 = clock end
            end
        end
    end)

    -- ponytail: a draw a cube, some 100 a tree for a second; one mesh a tree if a wood coming down is ever slow.
    core.render.pass("ogre:trees", 90, function()
        local left = {}
        for _, f in falling do
            local t = clock - f.t0
            local d = WAYS[f.way]
            if not f.gone or t < FALL + 0.6 then table.insert(left, f) end
            local a = math.pi / 2 * math.min(1, t / FALL) ^ 2.4       -- slowly at first, then all at once
            local sin, cos = math.sin(a), math.cos(a)
            for i, c in if f.gone then f.cubes else {} do
                -- u along the way it falls, from the edge it turns over; v up; s to the side
                local u = c[1] * d[1] + c[3] * d[2] - f.edge - 0.5
                local v = c[2] + 0.5
                local along, up = u * cos + v * sin + f.edge + 0.5, v * cos - u * sin
                local x = f.x + 0.5 + (if d[1] ~= 0 then along * d[1] else c[1])
                local z = f.z + 0.5 + (if d[2] ~= 0 then along * d[2] else c[3])
                if t < FALL then
                    core.render.model(if c[4] == 1 then f.log else f.leaf, x, f.y + up, z, 0, 1, a * d[2], -a * d[1])
                elseif i % 5 == 0 then                                -- the crown gone in a puff of dust and leaves
                    core.render.fx("smoke", x, f.y + math.max(0.5, up), z, 1.6, 110, 130, 80, 170, (t - FALL) / 0.6)
                end
            end
        end
        falling = left
    end)

    -- Orange and faint when shown, redder until the blow, full red while it lasts.
    core.render.pass("ogre:zones", 80, function()
        local left = {}
        for i, v in zones do
            local t = clock - v.t0
            if t < v.lead + v.last then
                local near = math.min(1, t / v.lead)
                local a = if near < 1 then 70 + 70 * near + 25 * math.sin(t * 14) else 170
                if v.light then a *= 0.5 end
                for _, q in v.strips do
                    core.render.box(q[1], q[2] + 0.04 + i * 0.004, q[3], q[4], 0.03, 1, 255, math.floor(130 * (1 - near) + 20), 20, math.floor(a))
                end
                table.insert(left, v)
            end
        end
        zones = left
    end)

    core.render.pass("ogre:waves", 100, function()
        local left = {}
        for _, v in waves do
            local t = clock - v[4]
            local r = t * WAVE_SPEED
            if r <= v[5] then
                local fade = 1 - r / v[5] * 0.6
                core.render.fx("ring", v[1], v[2] + 0.05, v[3], r, 255, 210, 90, math.floor(230 * fade), (t * 2) % 1)
                if r < 3 then core.render.fx("sparks", v[1], v[2] + 0.3, v[3], 4.0, 220, 180, 120, 255, r / 3) end
                table.insert(left, v)
            end
        end
        waves = left
        local ls = {}
        for _, v in sweeps do
            local t = clock - v[4]
            if t < 0.5 then
                core.render.fx("ring", v[1], v[2] + 1.5, v[3], SWEEP_R * (0.4 + t * 1.2), 255, 120, 160,
                               math.floor(220 * (1 - t * 2)), t * 2)
                table.insert(ls, v)
            end
        end
        sweeps = ls
        local lt = {}
        for _, v in stuns do
            local t = clock - v[4]
            if t < 2 then
                core.render.fx("sparks", v[1], v[2], v[3], 3.0, 255, 230, 120, math.floor(255 * (1 - t / 2)), (t * 1.5) % 1)
                core.render.fx("glow", v[1], v[2], v[3], 2.5, 255, 220, 100, math.floor(200 * (1 - t / 2)), 0.5)
                table.insert(lt, v)
            end
        end
        stuns = lt
    end)

    -- The beats the client knows for each dance (DANCES above): every beat a dot, strong ones yellow.
    core.hud.pass("ogre:bar", 100, function()
        if hp < 0 then return end
        local f = math.max(0, hp / whole)
        local asp = core.hud.aspect()
        if core.hud.zoom then core.hud.zoom(0.5, 0.06, core.hud.scale()) end
        core.hud.rect(0.5, 0.06, 0.6, 0.026, 30, 15, 25, 220)
        core.hud.rect(0.5 + 0.3 * (f - 1) / asp, 0.06, 0.6 * f, 0.018, 200, 60, 140, 255)
        core.hud.text(0.5, 0.1, `{NAME} -- {PHASE_NAMES[phase] or ""}`, 0.028)
        core.hud.text(0.5, 0.135, "{key:ogre:ballo}: challenge him to a dance-off", 0.024)
        if core.hud.zoom then core.hud.zoom() end

        local d = DANCES[dance]
        if d == nil or #d.strong == 0 then return end
        -- The track: dots come from the right to the circle in AHEAD seconds. x is a fraction of the width, a
        -- rect's w and h of the height: the lane is LANE tall-units wide round the middle.
        local AHEAD, Y, LANE = 2.0, 0.7, 0.7
        local half = LANE / 2 / asp                     -- the lane's half width, in fractions of the width
        local X0 = 0.5 - half + 0.03 / asp
        if core.hud.zoom then core.hud.zoom(0.5, Y, core.hud.scale()) end
        core.hud.rect(0.5, Y, LANE, 0.06, 20, 10, 20, 110)
        core.hud.rect(0.5, Y, LANE - 0.04, 0.004, 255, 255, 255, 90)
        core.hud.rect(X0, Y, 0.05, 0.05, 255, 255, 255, 60)
        core.hud.rect(X0, Y, 0.038, 0.038, 30, 15, 25, 200)
        local t = clock - dance_t0
        local first = math.ceil((t - 0.2) / d.beat)
        for b = first, first + math.ceil(AHEAD / d.beat) do
            local s = b * d.beat
            local dt = s - t
            if dt >= -0.2 and dt <= AHEAD and s < dance_len + 0.01 then
                local within = s % d.clip_len
                local strong = false
                for _, q in d.strong do
                    if math.abs(within - q) < 0.02 then strong = true end
                end
                local x = X0 + (dt / AHEAD) * (0.5 + half - 0.03 / asp - X0)
                local a = math.floor(255 * math.clamp(1 + dt / 0.2, 0, 1))
                if strong then
                    core.hud.rect(x, Y, 0.034, 0.034, 255, 210, 40, a)
                else
                    core.hud.rect(x, Y, 0.018, 0.018, 240, 240, 255, math.floor(a * 0.8))
                end
            end
        end
        if core.hud.zoom then core.hud.zoom() end
    end)
end
