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
-- Where he is: the square of Borgo Campana, one ruined village a world (mods/villages tells where, villages:borgo).
-- Before that is known, or for a test, /orco puts him in front of an admin. His model: tools/creature_cubes.py
-- `ogre` (creatures_ogre.py, ogre_clips.py, whose BEATS are copied below). His sounds: tools/make_ogre_sounds.py.

local side = core.side()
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

local heard: (string) -> () = function(_) end

if serving then
    local MODEL = core.register_model("ogre:ogre", "ogre.gltf")
    core.register_model("ogre:statuette_ogre_held", "statuette_ogre_held.gltf")
    core.register_item("ogre:statuette_ogre", 16)
    local KIND = "ogre:ogre"
    core.ecs.component(KIND, { "hp" })
    -- The bell he wore as a hat, given to whoever beat him: the village's, for its bell tower (mods/villagers).
    local BELL = core.register_node("ogre:campana", 196, 150, 60, true, 0, "", 0, 2.0, "metal")
    core.node_box(BELL, 0.1, 0.0, 0.1, 0.9, 0.95, 0.9)
    core.command("orco", "[lotta|fase2|fase3|resa|perdona|caccia|casa|nuovo|via|<clip>] -- the dancing ogre, to try him",
                 "admin")
    core.page_register("ogre", "L'Orco Tarantolone")
    core.net.open()

    core.event.define("ogre:beaten", { fields = { player = "number", forgiven = "boolean", x = "number", y = "number",
                                                  z = "number", council = "string" }, cancellable = false })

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
    local target: number? = nil         -- whom the break dance rolls at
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
    local sat_until = 0.0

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

    local function play(name: string)
        dance, dance_t0, beats_done = name, clock, 0
        if ogre ~= 0 then core.ecs.clip(ogre, name) end
        stop_music()
        local d = DANCES[name]
        if d and d.music then
            music_range = if name == "idle" then 110 else 80
            music = core.sound_loop(d.music, ox, oy + 5, oz, music_range, 1.0)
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

    local function remove()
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
        ogre = core.ecs.spawn(KIND, x, y, z) or 0
        if ogre == 0 then return end
        core.ecs.visible(ogre, true)
        core.ecs.model(ogre, MODEL)
        core.ecs.box(ogre, 3.0, 10.0)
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
        local name = r[round_at]
        if name == "breakdance" then
            local p, px, pz = nearest(FAR)
            target = p
            if p then
                local dx, dz = px - ox, pz - oz
                local l = math.max(0.1, math.sqrt(dx * dx + dz * dz))
                roll_dx, roll_dz = dx / l, dz / l
            end
        end
        play(name)
    end

    -- An attack reaches player p: struck on the ground, a contrattempo in the air.
    local function attack(p: number, damage: number, push: number, fx: number, fz: number)
        if (struck[p] or -1) > clock - 0.4 then return end
        struck[p] = clock
        if airborne(p) then
            if not swift[p] then
                swift[p] = true
                core.notice(p, "Contrattempo! Your next blow is stronger.")
            end
            return
        end
        core.damage(p, damage)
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

    local function strong_beat(n: number)
        if not fighting then return end
        if dance == "valzer" then
            if n % 2 == 0 then return end      -- every other bar: a valzer is slow
            core.play_sound("ogre:spazzata", ox, oy + 5, oz)
            to_near(string.format("sweep %.1f %.1f %.1f", ox, oy, oz))
            for _, p in near_players(SWEEP_R) do
                local _, y = core.player_pos(p)
                if (y :: number) > oy - 3 and (y :: number) < oy + 9 then attack(p, 3, 9, ox, oz) end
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
            core.play_sound("ogre:campana", ox, oy + 8.6, oz)
            to_near(string.format("stun %.1f %.1f %.1f", ox, oy + 8.6, oz))
            core.notice(p, "You rang his bell!")
            play("stordito")
        end
    end)

    -- An arrow at the bell: whoever holds a bow and looks at it when he is struck by something that is not a blow.
    local function arrow_struck(d: number)
        local by = oy + 8.6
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

    local function step(dt: number)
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
            ox += -math.sin(facing) * 2.2 * dt
            oz += -math.cos(facing) * 2.2 * dt
            oy = floor_at(ox, oy, oz)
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
        end

        -- Where he goes: after the nearest player, round his home, slowly in the valzer and the tarantella; the
        -- break dance's roll in its second half, straight on through whatever is in the way.
        if fighting then
            local p, px, pz = nearest(FAR)
            local speed = if dance == "valzer" then 1.6 elseif dance == "tarantella" then 1.2 else 0.0
            if dance == "breakdance" and t >= 4.0 and t < 7.5 then
                local nx, nz = ox + roll_dx * ROLL_SPEED * dt, oz + roll_dz * ROLL_SPEED * dt
                if home == nil or (nx - home[1]) ^ 2 + (nz - home[3]) ^ 2 < LEASH * LEASH * 1.5 then
                    ox, oz = nx, nz
                    smash(ox + roll_dx * 3, oz + roll_dz * 3)
                end
                for _, q in near_players(ROLL_R + 1) do attack(q, 6, 12, ox, oz) end
                if math.floor(t * 2) ~= math.floor((t - dt) * 2) then core.play_sound("ogre:rotola", ox, oy, oz) end
            elseif dance == "breakdance" and t < 4.0 then
                for _, q in near_players(ROLL_R) do attack(q, 4, 10, ox, oz) end
            elseif p and speed > 0 then
                -- Past his leash (the roll took him there) he dances back towards his square first.
                if home and (ox - home[1]) ^ 2 + (oz - home[3]) ^ 2 > LEASH * LEASH then
                    px, pz = home[1], home[3]
                end
                local dx, dz = px - ox, pz - oz
                local l = math.sqrt(dx * dx + dz * dz)
                if l > 7 then
                    local nx, nz = ox + dx / l * speed * dt, oz + dz / l * speed * dt
                    local was = if home then (ox - home[1]) ^ 2 + (oz - home[3]) ^ 2 else 0
                    local now = if home then (nx - home[1]) ^ 2 + (nz - home[3]) ^ 2 else 0
                    if home == nil or now < LEASH * LEASH or now < was then ox, oz = nx, nz end
                end
            end
            if p and dance ~= "valzer" and dance ~= "breakdance" then
                local want = yaw_to(px, pz)
                local dd = (want - facing + math.pi) % (2 * math.pi) - math.pi
                facing += math.clamp(dd, -1.5 * dt, 1.5 * dt)
            elseif p and dance == "breakdance" and t >= 4.0 then
                facing = math.atan2(-roll_dx, -roll_dz)
            end
            oy = floor_at(ox, oy, oz)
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
                            attack(p, 5, 6, w[1], w[3])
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
        elseif DANCES[what] or what == "walk" or what == "run" or what == "seduto" or what == "lavoro"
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

    heard = function(text: string)
        local w = string.split(text, " ")
        if w[1] == "hp" then
            hp, whole, phase = tonumber(w[2]) or -1, math.max(1, tonumber(w[3]) or 1), tonumber(w[4]) or 1
        elseif w[1] == "dance" then
            dance, dance_len = w[2] or "", tonumber(w[3]) or 0
            dance_t0 = clock - (tonumber(w[4]) or 0)
        elseif w[1] == "wave" then
            table.insert(waves, { tonumber(w[2]) or 0, tonumber(w[3]) or 0, tonumber(w[4]) or 0, clock,
                                  tonumber(w[5]) or WAVE_REACH })
        elseif w[1] == "sweep" then
            table.insert(sweeps, { tonumber(w[2]) or 0, tonumber(w[3]) or 0, tonumber(w[4]) or 0, clock })
        elseif w[1] == "stun" then
            table.insert(stuns, { tonumber(w[2]) or 0, tonumber(w[3]) or 0, tonumber(w[4]) or 0, clock })
        end
    end
    if not serving then
        core.event.on("core:net_message", function(ev) heard(ev.text :: string) end)
    end
    core.event.on("core:tick", function(ev) clock += ev.dt :: number end)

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
