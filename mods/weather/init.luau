--!strict
-- weather: rain, snow where it is cold, storms with lightning, and seasons.
--
-- The server keeps one sky for the world: clear for a while, then rain (or a
-- storm) for three to eight minutes; how long it stays clear and how often it
-- storms is the season's (SEASONS). What falls on a player is the sky over
-- their biome: snow in the tundra and on the peaks -- and everywhere in
-- winter -- nothing in the desert, rain anywhere else. Every two seconds it tells each
-- player's machine what falls there; the machine draws it round the body
-- (core.render.box, stopped by whatever is overhead) and greys its sky
-- (core.overcast), fading both in and out. Seen through a portal from another
-- world, the opening shows this world's own sky: its rain falling and its grey,
-- told to everybody looking in, and heard from loops at the openings.
--
-- While it rains the fields under the open sky are watered (farm:rain), and
-- snow settles a layer thick on the ground of the cold biomes near players. A
-- storm strikes the ground near a player every few seconds: a bolt everybody
-- sees, thunder from where it fell, eight points off anybody within three
-- nodes of it.
--
-- Seasons: five days each (a hundred minutes at the engine's day), counted
-- across a restart in the mod's storage. The leaves turn with them -- each
-- machine marks them (core.node_foliage) and colours them (core.foliage),
-- fading from the last season's colour over the first day -- the fields slow
-- in autumn and stop in winter unless a lamp lights them (farm:season), and
-- in winter the snow settles everywhere but the desert and melts in spring.
--
--   /weather [clear|rain|storm] [minutes]   -- admin: the sky now, or for how long
--   /season [spring|summer|autumn|winter]   -- admin: the season now, or set it
local DAYS = 5   -- a season
local SEASONS = {   -- clear between showers (s), one shower in `storm` a storm, leaves' colour
    { name = "spring", clear = { 300, 720 },  storm = 5, leaf = { 255, 255, 255, 0 } },
    { name = "summer", clear = { 720, 1500 }, storm = 2, leaf = { 70, 150, 40, 0.25 } },
    { name = "autumn", clear = { 480, 960 },  storm = 5, leaf = { 240, 120, 30, 0.85 } },
    { name = "winter", clear = { 480, 960 },  storm = 8, leaf = { 150, 125, 95, 0.75 } },
}
local FOLIAGE = { "trees:leaves", "woods:birch_leaves", "woods:jungle_leaves", "woods:acacia_leaves",
                  "woods:dark_oak_leaves" }   -- spruce stays green
local WET_MIN, WET_MAX = 180, 480
local BOLT_MIN, BOLT_MAX = 6, 18
local BOLT_HURT, BOLT_REACH = 8, 3
local SNOWS: { [string]: boolean } = { ["core:tundra"] = true, ["core:peaks"] = true }

local side    = core.side()
local serving = side ~= "client"
local drawing = side ~= "server"

-- What this machine draws: rain, snow, storm, dry or none, and the last bolt.
local falling = "none"
-- And the sky of this world as a whole (k), told to everybody in it and to
-- every portal looking in: what is drawn round the eye when this world is
-- seen through an opening from another one, where nobody's body is in it.
local sky_seen, winter_seen = "clear", false
local bolt_x, bolt_y, bolt_z, bolt_age = 0, 0, 0, 99
local season, season_frac = 1, 0   -- which of SEASONS, and how far through it, 0..1

local function heard(text: string)
    local kind = string.match(text, "^w (%a+)$")
    if kind then
        falling = kind
        return
    end
    local whole, cold = string.match(text, "^k (%a+) (%d)$")
    if whole then
        sky_seen, winter_seen = whole, cold == "1"
        return
    end
    local s, f = string.match(text, "^s (%d) (%S+)$")
    if s then
        season, season_frac = tonumber(s) or 1, tonumber(f) or 0
        return
    end
    local x, y, z = string.match(text, "^b (%S+) (%S+) (%S+)$")
    if x then
        bolt_x, bolt_y, bolt_z, bolt_age = tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0, 0
    end
end

if serving then
    core.net.open()
    local LAYER = core.register_node("weather:snow", 244, 248, 252, false, 0, "", 0, 0.15, "soil")
    core.node_box(LAYER, 0.0, 0.0, 0.0, 1.0, 0.125, 1.0)

    local day = tonumber(core.storage_get("day")) or 0
    local last_t = core.time_of_day()
    local sky = "clear"
    local left = 0
    local told: { [number]: string } = {}
    local told_season: { [number]: string } = {}

    local function season_at(): (number, number)
        return (day // DAYS) % 4 + 1, ((day % DAYS) + core.time_of_day()) / DAYS
    end
    season = season_at()
    left = math.random(SEASONS[season].clear[1], SEASONS[season].clear[2])
    local function winter(): boolean
        return season == 4
    end
    local since, bolt_in = 0, BOLT_MAX
    local sky_told, sky_told_in = "", 0

    local function send(p: number, text: string)
        if drawing then
            heard(text)
        else
            core.net.send(p, text)
        end
    end

    -- The server's sky (core.overcast): what the weather makes of it, or
    -- darker if another mod asks (weather:darken -- mods/sky's eclipse).
    core.event.define("weather:darken", { fields = { amount = "number" }, cancellable = false })
    local grey, darker = 0.0, 0.0
    local function overcast()
        core.overcast(math.max(grey, darker))
    end
    core.event.on("weather:darken", function(ev)
        darker = math.clamp(ev.amount, 0, 1)
        overcast()
    end)

    local function set_sky(what: string, secs: number)
        if (what == "clear") ~= (sky == "clear") then
            core.event.emit("farm:rain", { on = what ~= "clear" })
        end
        sky, left = what, secs
        -- A storm is dark enough for the creatures of the dark, and keeps the
        -- sun off them.
        grey = if what == "storm" then 1 elseif what == "clear" then 0 else 0.75
        overcast()
        core.log(`weather: {what} for {math.floor(secs / 60)} min`)
    end

    -- What falls on a column, from the sky over it. Nothing in the room of
    -- pocket halls (mods/pocket): it is all indoors, and its sky is nobody's.
    local INDOORS = core.room() == "pockets"
    local function falls(x: number, z: number): string
        if sky == "clear" or INDOORS then
            return "none"
        end
        local b = core.biome(x, z)
        if b == "core:desert" then
            return "dry"
        elseif SNOWS[b] or winter() then
            return "snow"
        end
        return sky
    end

    -- The first cell from the top that is not air, from y + up down to y - down.
    local function ground(x: number, y: number, z: number, up: number, down: number): (number?, number)
        for gy = y + up, y - down, -1 do
            local id = core.get_block(x, gy, z)
            if id == nil then
                return nil, 0   -- not in memory: no ground known
            elseif id ~= 0 then
                return gy, id

            end
        end
        return nil, 0
    end

    -- The rain going round each player it falls on, by player: its loop and
    -- what it was started for, a storm louder than a shower.
    local RAIN_GAIN: { [string]: number } = { rain = 0.35, storm = 0.6 }
    local rain_loops: { [number]: { id: number, kind: string } } = {}
    -- And at each opening onto another room (--portal-to @ROOM), by opening:
    -- a loop is heard through the portals (core.sound_loop), so whoever looks
    -- in from over there hears the rain they see falling in the opening --
    -- code a world sends to the players' machines plays no sound of its own.
    -- Under the same sky as the ground there: snow and sand are quiet.
    local MOUTHS = 28   -- net::kMaxMouths
    local mouth_loops: { [number]: { id: number, kind: string } } = {}

    local function strike(p: number)
        local px, py, pz = core.player_pos(p)
        if px == nil or py == nil or pz == nil then
            return
        end
        local a, r = math.random() * math.pi * 2, 10 + math.random() * 30
        local x, z = math.floor(px + math.cos(a) * r), math.floor(pz + math.sin(a) * r)
        local gy = ground(x, math.floor(py), z, 30, 30)
        if gy == nil then
            return
        end
        local bx, by, bz = x + 0.5, gy + 1, z + 0.5
        for _, q in core.players() do
            send(q, `b {bx} {by} {bz}`)
            local qx, qy, qz = core.player_pos(q)
            if qx and qy and qz and (qx - bx) ^ 2 + (qy - by) ^ 2 + (qz - bz) ^ 2 < BOLT_REACH ^ 2 then
                core.damage(q, BOLT_HURT)
            end
        end
        core.play_sound("weather:thunder", bx, by, bz)
    end

    -- A few columns near a player in the snow get their layer.
    local function settle(px: number, py: number, pz: number)
        for _ = 1, 6 do
            local x, z = math.floor(px) + math.random(-24, 24), math.floor(pz) + math.random(-24, 24)
            local b = core.biome(x, z)
            if SNOWS[b] or (winter() and b ~= "core:desert") then
                local gy, id = ground(x, math.floor(py), z, 24, 16)
                if gy and id ~= LAYER and core.node_solid(id) then
                    core.set_block(x, gy + 1, z, LAYER)
                end
            end
        end
    end

    local function set_season(s: number)
        season = s
        core.event.emit("farm:season", { name = SEASONS[s].name, left = DAYS - 1 - day % DAYS })
        local name = SEASONS[s].name
        core.log(`weather: {name}, day {day}`)
        for _, p in core.players() do
            core.notice(p, string.upper(string.sub(name, 1, 1)) .. string.sub(name, 2) .. " begins")
        end
    end
    -- At world_ready, not at load: mods that load after this one (the
    -- villagers' prices) listen too.
    core.event.on("core:world_ready", function()
        core.event.emit("farm:season", { name = SEASONS[season].name, left = DAYS - 1 - day % DAYS })
        -- The rule this mod reads, said to mods/rules for /rule and the World page.
        pcall(core.event.emit, "rules:declare", { name = "weather_cycle", default = "on",
            what = "The weather changes by itself", survival = false })
    end)

    core.event.on("core:tick", function(ev)
        local t = core.time_of_day()
        if t < last_t - 0.5 then   -- past midnight, or a night slept through
            day += 1
            core.storage_set("day", tostring(day))
            core.event.emit("farm:season", { name = SEASONS[season_at()].name, left = DAYS - 1 - day % DAYS })
        end
        last_t = t
        local s = season_at()
        if s ~= season then
            set_season(s)
        end
        -- The rule weather_cycle off (mods/rules) holds the sky as it is.
        if core.rule("weather_cycle") ~= "off" then
            left -= ev.dt
        end
        if left <= 0 then
            local is = SEASONS[season]
            if sky == "clear" then
                set_sky(if math.random(is.storm) == 1 then "storm" else "rain", math.random(WET_MIN, WET_MAX))
            else
                set_sky("clear", math.random(is.clear[1], is.clear[2]))
            end
        end
        -- The rain heard round each player in it (core.sound_loop), moved
        -- with them every tick: one voice however many are out in it, since
        -- loops of one name are heard as the nearest.
        for p, l in rain_loops do
            local x, y, z = core.player_pos(p)
            if x and y and z then
                core.sound_loop_move(l.id, x, y + 3, z)
            end
        end
        since += ev.dt
        bolt_in -= ev.dt
        if since < 2 then
            return
        end
        since = 0
        local now: { [number]: string } = {}
        local now_season: { [number]: string } = {}
        local _, frac = season_at()
        local season_text = `s {season} {math.floor(frac * 50) / 50}`
        local stormy: { number } = {}
        -- The whole sky, to everybody and to the portals looking in (0): the
        -- rain seen through an opening from another world. Said when it
        -- changes and every ten seconds, for a portal that opened since.
        local sky_text = `k {sky} {if winter() then 1 else 0}`
        sky_told_in -= 2
        if sky_text ~= sky_told or sky_told_in <= 0 then
            sky_told, sky_told_in = sky_text, 10
            if drawing then
                heard(sky_text)
            else
                core.net.send(0, sky_text)
            end
        end
        for _, p in core.players() do
            now_season[p] = season_text
            if told_season[p] ~= season_text then
                send(p, season_text)
            end
            local x, y, z = core.player_pos(p)
            if x and y and z then
                local kind = falls(math.floor(x), math.floor(z))
                now[p] = kind
                if told[p] ~= kind then
                    send(p, `w {kind}`)
                end
                if kind == "storm" then
                    table.insert(stormy, p)
                elseif kind == "snow" then
                    settle(x, y, z)
                end
            end
        end
        told, told_season = now, now_season
        -- And whose rain is going round, as loud as what falls on them.
        for p, l in rain_loops do
            if now[p] ~= l.kind then
                core.sound_loop_stop(l.id)
                rain_loops[p] = nil
            end
        end
        for p, kind in now do
            local gain = RAIN_GAIN[kind]
            if gain and rain_loops[p] == nil then
                local x, y, z = core.player_pos(p)
                if x and y and z then
                    local id = core.sound_loop("weather:rain", x, y + 3, z, 20, gain)
                    if id ~= 0 then
                        rain_loops[p] = { id = id, kind = kind }
                    end
                end
            end
        end
        for i = 0, MOUTHS - 1 do
            local l = mouth_loops[i]
            local kind = "none"
            local x, y, z = core.get_portal(i, 0), core.get_portal(i, 1), core.get_portal(i, 2)
            if core.portal_room(i) ~= "" then
                kind = falls(math.floor(x), math.floor(z))
            end
            if l and l.kind ~= kind then
                core.sound_loop_stop(l.id)
                mouth_loops[i], l = nil, nil
            end
            local gain = RAIN_GAIN[kind]
            if l then
                core.sound_loop_move(l.id, x, y, z)
            elseif gain then
                local id = core.sound_loop("weather:rain", x, y, z, 20, gain)
                if id ~= 0 then
                    mouth_loops[i] = { id = id, kind = kind }
                end
            end
        end
        if bolt_in <= 0 then
            bolt_in = math.random(BOLT_MIN, BOLT_MAX)
            if #stormy > 0 then
                strike(stormy[math.random(#stormy)])
            end
        end
    end)

    -- Snow out of the cold melts, and winter's snow in the spring.
    core.register_abm("weather:melt", { "weather:snow" }, 30.0, 4, function(cell)
        if not winter() and not SNOWS[core.biome(cell.x, cell.z)] then
            core.set_block(cell.x, cell.y, cell.z, 0)
        end
    end)

    core.command("weather", "[clear|rain|storm] [minutes] -- the sky now, or set it", "admin")
    core.event.on("core:command", function(ev)
        if ev.name ~= "weather" then
            return
        end
        local what, mins = string.match(ev.args, "^%s*(%a*)%s*(%d*)%s*$")
        if what == nil or what == "" then
            core.chat(ev.player, `Weather: {sky}, {math.ceil(left / 60)} min left.`)
        elseif what == "clear" or what == "rain" or what == "storm" then
            local n = tonumber(mins)
            local is = SEASONS[season]
            set_sky(what, if n then n * 60
                elseif what == "clear" then math.random(is.clear[1], is.clear[2])
                else math.random(WET_MIN, WET_MAX))
            bolt_in = 2
            core.chat(ev.player, `Weather: {sky} for {math.ceil(left / 60)} min.`)
        else
            core.chat(ev.player, "Usage: /weather [clear|rain|storm] [minutes]")
        end
    end)

    core.command("season", "[spring|summer|autumn|winter] -- the season now, or set it", "admin")
    core.event.on("core:command", function(ev)
        if ev.name ~= "season" then
            return
        end
        local what = string.match(ev.args, "^%s*(%a*)%s*$")
        for i, s in SEASONS do
            if s.name == what then
                day = (day // (DAYS * 4)) * DAYS * 4 + (i - 1) * DAYS
                core.storage_set("day", tostring(day))
            end
        end
        if what ~= nil and what ~= "" and SEASONS[season_at()].name ~= what then
            core.chat(ev.player, "Usage: /season [spring|summer|autumn|winter]")
            return
        end
        core.chat(ev.player, `Season: {SEASONS[season_at()].name}, day {day % DAYS + 1} of {DAYS}.`)
    end)
end

if drawing then
    core.event.on("core:net_message", function(ev)
        heard(ev.text)
    end)

    local R, TOP, FALL = 10, 14, 22   -- around the body, above its eyes, how far a drop falls
    local GREY = { rain = 0.75, storm = 1.0, snow = 0.6, dry = 0.25, none = 0 }
    local amount, clock, base_y = 0, 0, -1000
    local seen_at = 0   -- core.render.time when last drawn through an opening
    -- For what is seen through an opening: the blocks that say snow or sand.
    local SNOW_ID, LAYER_ID, SAND_ID = core.node_id("core:snow"), core.node_id("weather:snow"), core.node_id("core:sand")
    local cover: { [number]: number } = {}

    -- Where a drop over this column stops: on the first thing under the sky.
    local function stop_at(x: number, z: number, py: number): number
        local key = x * 1000003 + z
        local y = cover[key]
        if y == nil then
            y = py - FALL
            for gy = py + TOP, py - FALL, -1 do
                if core.get_block(x, gy, z) ~= 0 then
                    y = gy + 1
                    break
                end
            end
            cover[key] = y
        end
        return y
    end

    -- A number in [0, 1) for drop i, the same every frame.
    local function hash(i: number, k: number): number
        local v = math.sin(i * 12.9898 + k * 78.233) * 43758.5453
        return v - math.floor(v)
    end

    for _, n in FOLIAGE do
        local id = core.node_id(n)
        if id > 0 then
            core.node_foliage(id)
        end
    end
    -- The leaves' colour: the last season's, into this one's over its first fifth.
    local leaf = { 255, 255, 255, 0 }
    local function leaf_target(): { number }
        local from = SEASONS[(season + 2) % 4 + 1].leaf
        local to = SEASONS[season].leaf
        local k = math.min(1, season_frac / 0.2)
        return { from[1] + (to[1] - from[1]) * k, from[2] + (to[2] - from[2]) * k,
                 from[3] + (to[3] - from[3]) * k, from[4] + (to[4] - from[4]) * k }
    end

    local refresh = 0
    core.event.on("core:tick", function(ev)
        local want_leaf = leaf_target()
        for c = 1, 4 do
            leaf[c] += (want_leaf[c] - leaf[c]) * math.min(1, ev.dt * 0.5)
        end
        core.foliage(math.floor(leaf[1]), math.floor(leaf[2]), math.floor(leaf[3]), leaf[4])
        clock += ev.dt
        bolt_age += ev.dt
        local want = GREY[falling] or 0
        amount += math.clamp(want - amount, -ev.dt * 0.15, ev.dt * 0.15)
        core.overcast(amount)
        -- The bolt lights the land, by night too: a flash, a flicker, a
        -- second flash, fading out over half a second.
        core.sky_flash(if bolt_age < 0.07 then 1 elseif bolt_age < 0.13 then 0.25
            elseif bolt_age < 0.2 then 0.8 elseif bolt_age < 0.55 then 0.8 * (0.55 - bolt_age) / 0.35 else 0)
        refresh += ev.dt
        if refresh > 3 then
            refresh = 0
            cover = {}
        end
    end)

    core.render.pass("weather:fall", 40, function()
        if bolt_age < 0.4 then
            core.render.fx("bolt", bolt_x, bolt_y + 70, bolt_z, 0.6, 220, 230, 255, 255,
                           bolt_age / 0.4, bolt_x, bolt_y, bolt_z)
        end
        -- Through an opening from another world (core.render.eye's here is
        -- false) nobody's body is in this one and nothing was told about what
        -- falls on anybody: this world's whole sky (k), at full strength --
        -- its fading is the ticks', and a world seen from outside is not
        -- ticked -- timed by this machine's clock (core.render.time). Round a
        -- point ahead of the eye, not round the eye: the eye stands behind the
        -- far end of the opening, and what is between the two is cut away, so
        -- rain round it showed a drop or two. What falls by the ground there:
        -- snow on snow or in winter, nothing on sand, the sky's otherwise.
        --
        -- Its sky greys there too (core.overcast, on the world drawn), eased
        -- by that clock as the ticks ease it, and from where they left it:
        -- walked back into, the ticks go on from the same grey. (Its rain
        -- is heard out of the opening from the server's loops at its mouths:
        -- world code plays no sound.)
        local ex, ey, ez, here, lx, _, lz = core.render.eye()
        local kind, strength, t = falling, amount / math.max(0.01, GREY[falling] or 1), clock
        local px: number, py: number, pz: number = 0, 0, 0
        if here == false and ex ~= nil and ey ~= nil and ez ~= nil then
            local now = core.render.time()
            local dt = math.clamp(now - seen_at, 0, 0.25)
            seen_at = now
            kind = if sky_seen == "clear" then "none" elseif winter_seen then "snow" else sky_seen
            local want = GREY[kind] or 0
            amount += math.clamp(want - amount, -dt * 0.15, dt * 0.15)
            core.overcast(amount)
            if sky_seen == "clear" then
                return
            end
            local flat = math.sqrt((lx or 0) ^ 2 + (lz or 0) ^ 2)
            if flat > 0.01 then
                ex += (lx or 0) / flat * R
                ez += (lz or 0) / flat * R
            end
            local gx, gz = math.floor(ex), math.floor(ez)
            for gy = math.floor(ey), math.floor(ey) - 48, -1 do
                local id = core.get_block(gx, gy, gz)
                if id ~= nil and id ~= 0 then
                    if id == SNOW_ID or id == LAYER_ID then
                        kind = "snow"
                    elseif id == SAND_ID and not winter_seen then
                        kind = "dry"
                    end
                    break
                end
            end
            strength, t = amount / math.max(0.01, want), now
            px, py, pz = ex, ey - 1.6, ez
        else
            seen_at = core.render.time()
            local me = core.players()[1]
            if me == nil then
                return
            end
            local bx, by, bz = core.player_pos(me)
            if bx == nil or by == nil or bz == nil then
                return
            end
            px, py, pz = bx, by, bz
        end
        local snow = kind == "snow"
        local wet = kind == "rain" or kind == "storm" or snow
        if not wet or strength <= 0.02 then
            return
        end
        local fy = math.floor(py)
        if math.abs(fy - base_y) > 3 then
            base_y, cover = fy, {}
        end
        local count = math.floor((if snow then 360 elseif kind == "storm" then 600 else 450) * math.min(1, strength))
        local speed = if snow then 1.6 else 13
        local span = R * 2
        for i = 1, count do
            local x = px + (hash(i, 1) * span - px) % span - R
            local z = pz + (hash(i, 2) * span - pz) % span - R
            -- Where it is in the world, wrapped into the column over the
            -- player as x and z are: by the player's height, a jump lifted
            -- every flake with them (reported from play, 2026-12).
            local top = py + TOP
            local y = top - (top + t * speed * (0.85 + hash(i, 3) * 0.3) + hash(i, 4) * FALL) % FALL
            if snow then
                x += math.sin(t * 1.3 + i) * 0.3
                z += math.cos(t * 1.1 + i * 0.7) * 0.3
            end
            if y > stop_at(math.floor(x), math.floor(z), base_y) then
                if snow then
                    core.render.box(x, y, z, 0.07, 0.07, 0.07, 245, 248, 255, 230)
                else
                    core.render.box(x, y, z, 0.03, 0.6, 0.03, 175, 195, 225, 170)
                end
            end
        end
    end)
end
