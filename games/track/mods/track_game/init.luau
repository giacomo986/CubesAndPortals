--!strict
-- track_game: a timed lap of track_core's loop. The start line and three
-- checkpoints -- painted by a stage here, so where they are is written once --
-- the server timing every player across them, and the HUD on the player's
-- machine.
--
-- The SERVER keeps the time. It reads each player's accepted position once a
-- step and puts the moment a line was crossed between two of them, so a lap is
-- timed to a fraction of a step and not to a whole one. The player's machine
-- counts up from "go" to show a running time, and shows the server's number
-- when a lap ends.
--
-- A player arrives ON FOOT and walks up to a kart: a right click on one
-- (track_core's block, drawn as the kart it is) puts them in it -- driving,
-- the size of a kart, drawn as one, and the camera behind it -- held for a
-- countdown, and let go at zero. F gets them out, and the
-- kart is parked beside them. The best laps are kept by name in the world
-- file: a player who leaves and comes back, or finds the server restarted,
-- finds their best again, and everybody sees the fastest few.
--
-- `side = both`, as yafps_game: the server runs the first half, a player's
-- machine the second, and a process that is its own server runs both.

local GROUND = 20

-- Across the road, in the order a lap meets them. A line stands at `at` on
-- `axis` and counts when crossed towards `dir`; `from`..`to` are the road's
-- cells along the other coordinate. The first is the start and the finish.
--
-- Tracks, each its own lines: the loop, the ring south of the paddock,
-- the grand circuit east of the loop and the loops track west of it (where
-- track_core puts them), and the Inferno track. A player
-- laps whichever track's start line they crossed last, and each track keeps its
-- own best laps and board -- the loop's under the keys it always had.
--
-- `line`: a way round as "x,z;x,z;...", from just past the start line to just
-- before it -- the road's middle at each corner, and the middle of each bend
-- (track_core's turtle, the pieces' tracks), and on a loop the furthest its
-- way up goes (a quarter of its line, src/core/track/piece.cpp), then where it
-- comes down beside it. What the scripted driver laps
-- (tools/track.sh --lap) and what a driver bot would follow. The portal
-- track's keeps left into the portal over its finger; the far side's points
-- are there for a driver that misses it.
type Gate = { axis: string, at: number, dir: number, from: number, to: number, inferno: boolean?, y: number? }
type Track = { key: string, line: string?, gates: { Gate }, paint: boolean?, custom: boolean?, level: number?, length: number?,
               sx: number?, sz: number?, owner: string? }
local TRACKS: { Track } = {
    { key = "",
      line = "104,20;108,24;108,104;104,108;24,108;20,104;20,24;24,20", gates = {
        { axis = "x", at = 40, dir = 1,  from = 17,  to = 23 },    -- south straight, running +x
        { axis = "z", at = 64, dir = 1,  from = 105, to = 111 },   -- east, +z
        { axis = "x", at = 64, dir = -1, from = 105, to = 111 },   -- north, -x
        { axis = "z", at = 64, dir = -1, from = 17,  to = 23 },    -- west, -z
    } },
    { key = "ring",
      line = "112,-60;103.5,-63.5;100,-72;100,-112;103.5,-120.5;112,-124;152,-124;160.5,-120.5;164,-112;164,-72;160.5,-63.5;152,-60;120,-60", gates = {
        { axis = "x", at = 113, dir = -1, from = -64, to = -57 },  -- north side, over its flat squares
        { axis = "z", at = -73, dir = -1, from = 96, to = 103 },   -- west, before the wall ride
        { axis = "x", at = 140, dir = 1,  from = -128, to = -121 }, -- south, after the jump
        { axis = "z", at = -92, dir = 1,  from = 160, to = 167 },  -- east, the banked side
    } },
    { key = "grand",
      line = "168,32;240,32;251.3,36.7;256,48;256,72;260.7,83.3;272,88;288,88;299.3,92.7;304,104;304,136;299.3,147.3;288,152;192,152;180.7,147.3;176,136;176,96;171.3,84.7;160,80;144,80;132.7,75.3;128,64;128,48;132.7,36.7;144,32", gates = {
        { axis = "x", at = 160, dir = 1,  from = 24,  to = 39 },   -- the start straight
        { axis = "x", at = 280, dir = 1,  from = 80,  to = 95 },   -- after the first S
        { axis = "x", at = 240, dir = -1, from = 144, to = 159 },  -- after the jump
        { axis = "z", at = 104, dir = -1, from = 168, to = 183 },  -- before the second S
    } },
    -- Half in the Inferno, games/inferno's room (track_core, and inferno_track
    -- there): west from the paddock through frame A into it, two checkpoints
    -- there, and one back in the world. `paint`: its road has every line
    -- painted on it, the start and the marks. `inferno`: a gate in that room,
    -- which this mod times when it runs there.
    { key = "inferno",
      line = "40,-4.5;-213.5,-4.5;-213.5,-52.5;-178.5,-52.5;-178.5,-28.5;66.5,-28.5;66.5,-4.5;55,-4.5", paint = true, gates = {
        { axis = "x", at = 55, dir = -1, from = -8, to = -1 },     -- west, towards frame A
        { axis = "z", at = -30, dir = -1, from = -217, to = -210, inferno = true }, -- south
        { axis = "z", at = -40, dir = 1,  from = -182, to = -175, inferno = true }, -- north to C
        { axis = "x", at = 20, dir = 1,  from = -32, to = -25 },   -- out of D, east
    } },
    -- West of the loop (track_core), reached from the Inferno track's road: a
    -- wide loop, down to one lane, a tall loop out to the left and one out to
    -- the right, then two low ones. Its checkpoints are the tops of the wide
    -- and the tall loops, crossed the way only a kart
    -- upside down over one goes: at the bottom of a loop its way back down is
    -- beside its way up, and a kart that went across there missed the loop.
    { key = "loops",
      line = "0,56;0,68!;-16,72;-16,80;-20.7,91.3;-32,96;-48,92;-56,92;-74,92!;-80,100;-88,100;-96.5,96.5;-100,88;-100,70!;-92,64;-92,53!;-100,48;-100,37!;-92,32;-88.5,23.5;-80,20;-48,20;-32,16;-16,16;-4.7,20.7;0,32", gates = {
        { axis = "z", at = 40, dir = 1,  from = -8,   to = 7 },    -- the start straight, +z
        { axis = "z", at = 64, dir = -1, from = -24,  to = 7 },    -- over the wide loop
        -- over the tall loop to the left: its top, where the kart goes back +x
        -- upside down, is 12 into it (x -68); at -76 no kart ever crossed it
        -- that way and no lap of this track was ever timed (2026-11-30)
        { axis = "x", at = -68, dir = 1, from = 88,   to = 103 },
        { axis = "z", at = 76, dir = 1,  from = -104, to = -89 },  -- over the tall loop to the right
    } },
    -- South west of the paddock (track_core), two lanes round a rectangle
    -- with a finger out of its south side; a portal over the finger's left
    -- lane (PORTAL_TRACK, below) skips it. No line is in the finger.
    { key = "portal",
      line = "0,-64;-40,-64;-51.3,-68.7;-56,-80;-56,-112;-51.3,-123.3;-40,-128;-24,-128;-12.7,-132.7;-12.5,-144;-12.5,-160;-8,-176;-8,-216;-3.3,-227.3;8,-232;19.3,-227.3;24,-216;24,-152;24,-136;28.7,-124.7;40,-120;48,-120;59.3,-115.3;64,-104;64,-80;59.3,-68.7;48,-64;24,-64", gates = {
        { axis = "x", at = 8,   dir = -1, from = -72,  to = -57 },  -- the north straight, -x
        { axis = "z", at = -100, dir = -1, from = -64, to = -49 },  -- west, -z
        { axis = "x", at = -32, dir = 1,  from = -136, to = -121 }, -- south, before the finger
        { axis = "z", at = -92, dir = 1,  from = 56,   to = 71 },   -- east, +z
    } },
}
-- And the players' own, appended once the world file is read (below): the
-- start line and checkpoints put down with track_core's tools, wherever the
-- pieces were built. `key` is "custom<n>", n the start line it is, so each
-- start line has a board of its own; `owner` the name of whoever put it down.

-- The trial for the Chiave della Corsa (mods/keys): three laps of the Inferno
-- track in a row, each faster than the engineer's. A lap over it starts the
-- count again. ponytail: a time, not a ghost kart to race; a ghost wants the
-- engineer's lap recorded and replayed in both rooms.
local ENGINEER = 24.0   -- Giacomo's own lap 19.9 s; 32 (the scripted driver's pace) was too easy (2026-11-30)
-- By name: a player's state here is made again each time a lap brings them
-- back from the Inferno.
local under: { [string]: number } = {}
-- Come by a survival site (mods/keys' keys:level), the time to beat is that
-- site's: 1.3 - 0.035 d of the engineer's (d 1 30.4 s, d 4 27.8 s, d 10 22.8 s).
local beat: { [string]: number } = {}
if core.side() ~= "client" then
    core.event.on("keys:level", function(ev)
        beat[core.player_name(ev.player)] = ENGINEER * (1.3 - 0.035 * ev.d)
    end)
end
function engineer_lap(p: number, s: any, lap: number)
    local target = beat[s.name] or ENGINEER
    if core.bag_count(p, "keys:pista") > 0 and beat[s.name] == nil then return end
    local n = if lap < target then (under[s.name] or 0) + 1 else 0
    under[s.name] = n
    if n >= 3 then
        under[s.name] = 0
        core.notice(p, "Tre giri sotto il mio vecchio tempo.")
        core.event.emit("keys:earned", { player = p, key = "pista" })
    else
        core.notice(p, string.format("Il mio vecchio tempo: %.1f s. Giri di fila sotto: %d di 3.", target, n))
    end
end

-- Which room this is: the track's, or the Inferno's, where this mod runs too
-- for the Inferno track's side of a lap. A gate is timed, and painted, in its
-- own room only.
-- By track_core's road, which only the track's room has: "inferno:scoria"
-- read 0 here when this mod loaded before the Inferno's (from 2026-10-31 the
-- Inferno's copy then stopped on track_core:laid and never ran).
local INFERNO = core.node_id("track_core:road") == 0
-- The power-ups' sounds: track_core's, or inferno_track's copies in the Inferno's room.
local SND = if INFERNO then "inferno_track:" else "track_core:"

-- A kart's engine: two loops of a two-stroke (tools/make_kart_engine.py), both
-- going round where the kart is. Standing it ticks over (engine_idle); moving
-- off, that fades into engine_drive by equal power over the first IDLE_TO of
-- the top speed, and engine_drive climbs in pitch with the speed, DRIVE_PITCH
-- from a stand to flat out -- only so far, so it still sounds like the
-- recording. A loop not heard is not moved.
type Motor = { ids: { number }, gains: { number }, gain: number }
local MOTOR = {
    NAMES = { "engine_idle", "engine_drive" },
    IDLE_TO = 0.25,
    DRIVE_PITCH = { 0.8, 1.6 },
    GAIN = 0.75,  -- a player's engine, as loud standing as flat out (a bot's too)
}
function MOTOR.start(x: number, y: number, z: number, gain: number): Motor
    local m: Motor = { ids = {}, gains = {}, gain = gain }
    for i, name in MOTOR.NAMES do
        m.ids[i] = core.sound_loop(SND .. name, x, y + 0.5, z, 28, if i == 1 then gain else 0)
        m.gains[i] = if i == 1 then 1 else 0
    end
    return m
end
-- At a fraction k of the top speed.
function MOTOR.set(m: Motor, x: number, y: number, z: number, k: number)
    k = math.clamp(k, 0, 1)
    local t = math.min(1, k / MOTOR.IDLE_TO)
    local want = { math.cos(t * math.pi / 2), math.sin(t * math.pi / 2) }
    local lo, hi = MOTOR.DRIVE_PITCH[1], MOTOR.DRIVE_PITCH[2]
    local pitch = { 1 + 0.15 * t, lo + (hi - lo) * k }
    for i, id in m.ids do
        if id ~= 0 and (want[i] > 0.01 or m.gains[i] > 0.01) then
            core.sound_loop_gain(id, math.floor(want[i] * m.gain * 100) / 100)
            if want[i] > 0.01 then
                core.sound_loop_move(id, x, y + 0.5, z)
                core.sound_loop_pitch(id, math.floor(pitch[i] * 100) / 100)
            end
        end
        m.gains[i] = want[i]
    end
end
function MOTOR.stop(m: Motor)
    for _, id in m.ids do
        if id ~= 0 then core.sound_loop_stop(id) end
    end
end
local function here(g: Gate): boolean
    return (g.inferno == true) == INFERNO
end

-- The start line a kart at x, z is at, by its track's index: within
-- LINE_REACH before or after it, across its road. Space there opens the menu
-- of how to lap (races) -- and is not a hop, the client claiming the key.
local LINE_REACH = 12
local function start_line_at(x: number, z: number): number?
    for i, tr in TRACKS do
        local g = tr.gates[1]
        if g ~= nil and here(g) then
            local along = (if g.axis == "x" then x else z) - (g.at + 0.5)
            local across = if g.axis == "x" then z else x
            if math.abs(along) <= LINE_REACH and across >= g.from - 1 and across <= g.to + 2 then
                return i
            end
        end
    end
    return nil
end


-- How long a player is held after getting in, before they may drive, in
-- seconds.
local COUNTDOWN = 3

-- A kart: 24 m/s flat out after two seconds of throttle, 6 in reverse, from top
-- speed to a stop in under a second, a wheel that turns 2.6 rad/s, and a speed
-- that fades by half in a little over a second off the throttle. As wide and as
-- long as the mesh, so its sides meet a wall where the wall is. `sprint` is the
-- top speed and `walk` the top speed in reverse, which is how a body that
-- drives reads them.
--
-- Here and not in track_core because here is what puts a player in one: the
-- world is on foot (core.movement) and a body gets these one at a time
-- (core.body_drive). On foot again is FOOT, which is what track_core declared.
--
-- `rise` is how high over the road a kart may go: 12, a ceiling it bounces off
-- -- and over the top of a wide loop (track_core), 11.1 up with nothing under
-- it the server counts as standing.
-- The walls are not what keeps it on the track -- a jump held at speed puts a
-- kart on top of one -- leaving the road is: half a second off it and the kart
-- is put back on the nearest road (OFF_ROAD). Ten and not a jump's height, so
-- that something that throws a kart up can come later.
local KART = { walk = 6, sprint = 24, jump = 8, gravity = -25, rise = 12,
               accel = 12, brake = 30, turn = 2.6, drag = 0.6,
               width = 1.7, length = 2.4 }
local FOOT = { walk = 4.8, sprint = 8, fly = 14, jump = 8, gravity = -25, width = 0.6 }

-- How many best laps everybody is shown.
local BOARD = 5

-- How long a kart may be off the road, in seconds, before it is put back on it.
local OFF_ROAD = 0.5

local side    = core.side()
local serving = side ~= "client"
local drawing = side ~= "server"

local clock = 0

local heard: (string) -> () = function(_) end

-- Asked for by the half on the player's machine, answered by the server's.
local get_out: (number) -> () = function(_) end
local respawn: (number) -> () = function(_) end
-- Space at a start line: the menu of how to lap (races, the server's half).
local at_line: (number) -> () = function(_) end
local use_item: (number, boolean) -> () = function(_, _) end

local function tell(player: number, text: string)
    if drawing then
        heard(text)
    else
        core.net.send(player, text)
    end
end

-- ===================================================================== server

if serving then
    core.net.open()

    core.register_mapgen("track_game:lines", function(_ctx)
        if INFERNO then
            return
        end
        local START = core.node_id("track_core:start")
        local MARK  = core.node_id("track_core:mark")
        local WALL  = core.node_id("track_core:wall")
        local LIGHT = core.node_id("track_core:light")
        if START == 0 or MARK == 0 then
            core.log("track_game: track_core is not loaded, so there is no road to paint")
            return
        end
        for i, g in TRACKS[1].gates do   -- (not a local: the chunk is at 200 registers)
            for w = g.from - 1, g.to + 1 do
                local x = if g.axis == "x" then g.at else w
                local z = if g.axis == "x" then w else g.at
                if w < g.from or w > g.to then
                    for y = GROUND, GROUND + 3 do   -- a post in each wall
                        core.set_block(x, y, z, WALL)
                    end
                else
                    core.set_block(x, GROUND - 1, z, if i == 1 then START else MARK)
                end
                core.set_block(x, GROUND + 4, z, LIGHT)   -- and a lit beam across
            end
        end
    end)

    -- Where along a step from (x0, z0) to (x1, z1) a gate was crossed the way
    -- it counts, as a fraction of the step, or nil.
    local function crossed(g: Gate, x0: number, z0: number, x1: number, z1: number): number?
        local a0 = if g.axis == "x" then x0 else z0
        local a1 = if g.axis == "x" then x1 else z1
        local line = g.at + 0.5
        if (a0 - line) * g.dir >= 0 or (a1 - line) * g.dir < 0 then
            return nil
        end
        local f = (line - a0) / (a1 - a0)
        local w = if g.axis == "x" then z0 + (z1 - z0) * f else x0 + (x1 - x0) * f
        if w < g.from or w > g.to + 1 then
            return nil
        end
        return f
    end

    local KART_NODE  = core.node_id("track_core:kart")
    local KART_MODEL = core.model_id("track_core:kart")
    local BULLET_MODEL = core.model_id("track_core:bullet")   -- a kart as a bullet (the power-up)
    -- The Inferno has the same robot as mods/robot's "robot:robot".
    local ROBOT_MODEL = core.model_id("track_core:robot")
    if ROBOT_MODEL == 0 then ROBOT_MODEL = core.model_id("robot:robot") end

    -- Held and let go by the KART's numbers: a hold says how fast a body may
    -- go and not what it is, so a body that drives is still driving at zero.
    --
    -- The jump is NOT zeroed, and it is what a held body needs: getting in
    -- puts the body on four sprung wheels and the chassis settles 1.07 higher
    -- than the feet that walked up to it, which a server that allows no rise at
    -- all refuses every claim (8 corrections in the first second, reported by
    -- the log). It is also what the ceiling a kart bounces off is measured by:
    -- a kart jumps on the spot while it is held, as it does on the road.
    -- The engine starting when a player gets in (mount): how long they are
    -- held for its sound, and when each one's engine loop may begin.
    local ENGINE_START = 1.4
    local engine_from: { [number]: number } = {}
    local function hold(p: number)
        core.body_movement(p, 0, 0, 0, KART.jump, KART.gravity, KART.rise)
    end
    local function release(p: number)
        core.body_movement(p, KART.walk, KART.sprint, 0, KART.jump, KART.gravity, KART.rise)
    end

    -- What a kart counts as the track under it: the road and its painted
    -- lines, a parked kart, which is standing on the road, and the track
    -- pieces with the cells under them (track_core's core.node_piece).
    local ROAD: { [number]: boolean } = {}
    local PIECE: { [number]: boolean } = {}   -- a track piece's blocks, road too
    -- The paddock and its ways to the tracks are ground and not road, and
    -- allowed on a lap all the same: a track may run through them.
    local function find_roads()
        for _, name in { "track_core:road", "track_core:start", "track_core:mark", "track_core:kart",
                         "track_core:inferno_road", "track_core:paddock" } do
            local id = core.node_id(name)
            if id ~= 0 then
                ROAD[id] = true
            end
        end
    end
    find_roads()
    -- Again once every mod has loaded: in the Inferno's room this one loads
    -- before inferno_track registers its road, and every kart there was off
    -- the road -- a bot put back again and again, a player's put-back never
    -- finding a road (2026-11-30).
    core.event.on("core:world_ready", function()
        -- a kart off a loop is put back, not hurt: cushioned boots for everybody (mods/falls)
        pcall(core.event.emit, "falls:shod", {})
        find_roads()
    end)
    -- And every other block of track_core's but its base, walls and lights:
    -- the track pieces and the cells under them, whatever pieces it grows.
    local NOT_PIECE: { [string]: boolean } = { base = true, wall = true, light = true, road = true, start = true,
                        mark = true, kart = true, inferno_road = true, paddock = true, scoria = true,
                        lava = true, glowrock = true, obsidian = true }
    for id = 1, 4095 do
        local name = core.node_name(id)
        if name == "" then
            break
        end
        local short = string.match(name, "^track_core:(.+)$")
        if short and not NOT_PIECE[short] then
            ROAD[id] = true
            PIECE[id] = true
        end
    end

    -- Whether the first solid thing under the feet is road. Over a wall it is
    -- the wall, inside the loop the grass, and past the ground that is loaded,
    -- nothing -- all of them off the road. A jump over the road is still over it.
    -- Off-road areas (track_core's tool, below): a rectangle of the map where
    -- a kart on a lap may drive whatever it drives on -- grass, sand, a hill
    -- -- so a track may leave the road and come back to it. { x0, z0, x1, z1, y },
    -- y the height its corner posts stand at.
    type Area = { x0: number, z0: number, x1: number, z1: number, y: number }
    local AREAS: { Area } = {}

    local function over_road(x: number, y: number, z: number): boolean
        local bx, bz = math.floor(x), math.floor(z)
        for _, a in AREAS do
            if bx >= a.x0 and bx <= a.x1 and bz >= a.z0 and bz <= a.z1 then
                return true
            end
        end
        for by = math.floor(y - 0.01), math.floor(y) - KART.rise - 2, -1 do
            local id = core.get_block(bx, by, bz)
            if id ~= 0 then
                if ROAD[id or 0] == true then
                    return true
                end
                break
            end
        end
        -- On a wall ride the road is beside the kart and not under it: the
        -- track counts as under it when a track PIECE is a node or two away
        -- at the kart's own height or under it -- a piece, so that
        -- the top of the loop's walls, beside its road, is still off it, and
        -- not over it, so that a kart fallen under a piece's road is. Down as
        -- far as a kart may be over the road: up a loop's far side the road
        -- under it is a few nodes back.
        for dx = -2, 2 do
            for dz = -2, 2 do
                for by = math.floor(y), math.floor(y) - KART.rise - 2, -1 do
                    if PIECE[core.get_block(bx + dx, by, bz + dz) or 0] then
                        return true
                    end
                end
            end
        end
        return false
    end

    -- The nearest place on the road a kart fits, ring by ring out from (x, z):
    -- a road cell with road round it and air over all nine, so a kart put there
    -- has no wall in it -- the loop's road, or a track piece's flat road, whose
    -- cells are about as full as a road's base (a quarter, just under) with
    -- air over them. How
    -- high to put it, or nil. The middle of that cell, or nil past 48 nodes.
    local LOOP_ROAD: { [number]: boolean } = {}
    local function find_loop_roads()
        for _, name in { "track_core:road", "track_core:start", "track_core:mark",
                         "track_core:inferno_road" } do
            -- Not one a room lacks: its id is 0, air, and in the Inferno's room
            -- every column of air then "fitted" -- a kart off its road was put
            -- back where it was, over and over.
            if core.node_id(name) ~= 0 then LOOP_ROAD[core.node_id(name)] = true end
        end
    end
    find_loop_roads()
    core.event.on("core:world_ready", function() find_loop_roads() end)
    local FILL = core.node_id("track_core:piece_fill")
    -- The loop's road at GROUND, or flat piece road whose cells are at `gy`.
    local function fits(cx: number, cz: number, gy: number): number?
        local loop, flat = gy == GROUND, true
        for dx = -1, 1 do
            for dz = -1, 1 do
                local x, z = cx + dx, cz + dz
                local at = core.get_block(x, gy, z)
                loop = loop and LOOP_ROAD[core.get_block(x, gy - 1, z) or 0] == true and at == 0
                local full = if at == FILL then core.get_facing(x, gy, z) else 0
                flat = flat and full >= 1 and full <= 9 and core.get_block(x, gy + 1, z) == 0
                if not loop and not flat then
                    return nil
                end
            end
        end
        return if loop then gy else gy + 0.3
    end
    -- Ring by ring out from the kart: the loop's road and pieces at GROUND,
    -- and within 24 nodes pieces at the kart's own height or up to eight
    -- under it -- a track built out in the country, on a hill, is put back on
    -- rather than left for the loop's road over there.
    local function road_near(x: number, y: number, z: number): (number?, number?, number?)
        local cx, cz, cy = math.floor(x), math.floor(z), math.floor(y)
        for r = 0, 48 do
            local bx: number?, bz: number?, by: number?, bd = nil, nil, nil, math.huge
            for dx = -r, r do
                local step = if math.abs(dx) == r then 1 else 2 * r
                for dz = -r, r, math.max(step, 1) do
                    local tx, tz = cx + dx, cz + dz
                    local function try(gy: number)
                        local fy = fits(tx, tz, gy)
                        if fy ~= nil then
                            local d = (tx + 0.5 - x) ^ 2 + (tz + 0.5 - z) ^ 2 + (fy - y) ^ 2
                            if d < bd then
                                bx, bz, by, bd = tx + 0.5, tz + 0.5, fy, d
                            end
                        end
                    end
                    try(GROUND)
                    if r <= 24 then
                        for gy = cy + 2, cy - 8, -1 do
                            -- only a piece's cell is worth the nine reads
                            if gy ~= GROUND and core.get_block(tx, gy, tz) == FILL then
                                try(gy)
                            end
                        end
                    end
                end
            end
            if bx ~= nil then
                return bx, bz, by
            end
        end
        return nil, nil, nil
    end

    -- The kart a player made for themself (/garage): three colours -- the
    -- bodywork, the trim, the rims, each 0 for the kart's own or 1..16 a dye
    -- -- and a part of each kind, 0 for the kart's own. Kept by name in the
    -- world file ("kart:<name>"). Worn on the kart while they drive
    -- (core.player_wear): each part not the kart's own in slots 1..5, which
    -- the client draws in place of the kart's (track_core's
    -- kart_<part>_<variant>), and the kart itself in slot 6, which paints it.
    local PARTS = {
        { key = "wheel", label = "Wheels",    variants = { "slick", "offroad", "retro", "dragon" } },
        { key = "nose",  label = "Nose",      variants = { "wedge", "ram", "shark", "dragon" } },
        { key = "pods",  label = "Side pods", variants = { "rocket", "slab", "dragon" } },
        { key = "pipes", label = "Exhaust",   variants = { "twin", "stack", "jet", "dragon" } },
        { key = "wing",  label = "Wing",      variants = { "spoiler", "twin", "fin", "dragon" } },
    }
    -- More variants from mods outside the game (an add-on with `rooms = all`):
    -- core.event.emit("track_game:kart_part", { part = "wing", variant = "flag",
    -- model = "kartflag:wing" }) once the world is ready. A variant joins the
    -- end of its part's list, so the ones before keep their numbers in every
    -- garage; one whose add-on is gone later reads as the kart's own.
    local EXTRA_MODEL: { [string]: string } = {}   -- "<part>_<variant>" -> model name
    core.event.define("track_game:kart_part", { fields = { part = "string", variant = "string", model = "string" },
                                                cancellable = false })
    core.event.on("track_game:kart_part", function(ev)
        for _, part in PARTS do
            if part.key == ev.part and core.model_id(ev.model) ~= 0 then
                if EXTRA_MODEL[`{ev.part}_{ev.variant}`] == nil then
                    table.insert(part.variants, ev.variant)
                end
                EXTRA_MODEL[`{ev.part}_{ev.variant}`] = ev.model
                core.log(`track_game: kart part {ev.part} '{ev.variant}' from {ev.model}`)
                return
            end
        end
        core.log(`track_game: no kart part '{ev.part}', or no model '{ev.model}'`)
    end)
    local PAINTS = { "Bodywork", "Trim", "Rims" }
    -- The sixteen dyes, in the engine's order (kDyeColours).
    local DYES: { { any } } = {
        { "white", 234, 236, 236 }, { "orange", 240, 118, 20 }, { "magenta", 190, 68, 180 },
        { "light blue", 58, 176, 218 }, { "yellow", 248, 198, 40 }, { "lime", 112, 186, 26 },
        { "pink", 238, 142, 172 }, { "gray", 62, 68, 72 }, { "light gray", 142, 142, 136 },
        { "cyan", 22, 138, 146 }, { "purple", 122, 42, 172 }, { "blue", 52, 56, 158 },
        { "brown", 114, 72, 40 }, { "green", 84, 110, 28 }, { "red", 160, 38, 34 }, { "black", 20, 20, 24 },
    }
    type Garage = { paint: { number }, part: { number } }
    local garage: { [string]: Garage } = {}   -- name -> { paint = { 3 }, part = { 5 } }

    -- A garage's kart from its words: the three paints, then the five parts.
    local function garage_from(kept: string): Garage
        local w = string.split(kept, " ")
        local g: Garage = { paint = {}, part = {} }
        for i = 1, 3 do
            g.paint[i] = math.clamp(tonumber(w[i]) or 0, 0, #DYES)
        end
        for i, part in PARTS do
            local v = tonumber(w[3 + i]) or 0
            g.part[i] = if v >= 1 and v <= #part.variants then v else 0   -- a part whose add-on is gone: the kart's own
        end
        return g
    end

    local function garage_words(g: Garage): string
        return `{table.concat(g.paint, " ")} {table.concat(g.part, " ")}`
    end

    local function kart_of(name: string): Garage
        local g = garage[name]
        if g == nil then
            -- Every room's, since the Inferno's is on the way of a lap. What
            -- the track's room kept for itself before that moves over.
            local kept = core.shared_storage_get(`kart:{name}`)
            if kept == "" then
                kept = core.storage_get(`kart:{name}`)
                if kept ~= "" then core.shared_storage_set(`kart:{name}`, kept) end
            end
            g = garage_from(kept)
            garage[name] = g
        end
        return g
    end

    -- A garage's kart as worn: its tint, and its parts' models (0 for the
    -- kart's own).
    local function kart_look(g: Garage): (number, { number })
        local parts = {}
        for i, part in PARTS do
            local v = g.part[i]
            local key = if v > 0 then `{part.key}_{part.variants[v]}` else ""
            parts[i] = if v > 0 then core.model_id(EXTRA_MODEL[key] or `track_core:kart_{key}`) else 0
        end
        return g.paint[1] + g.paint[2] * 32 + g.paint[3] * 1024, parts
    end

    -- Puts a driver's kart on them, or takes it off a body on foot: for
    -- everybody else here, and for their own machine ("dress", the half below).
    type Item = { what: string, uses: number, ready: number }
    type Racer = { x: number, y: number, z: number, track: number?, next: number, lapping: boolean,
                   started: number, name: string, held: number, driving: boolean, off: number, skip: number,
                   items: { Item }, boost: number, star: number, spin: number, slow: number, speeds: string?,
                   yaw: number?, alt: { track: number, started: number }?,
                   -- the race order (race_order): laps done since getting in, the place
                   -- in it and how many are in it, 0 0 for none
                   laps: number, place: number, of: number,
                   -- how fast it was seen going, for a bump; when it was last recorded
                   -- for a ghost, and which ghost its machine has
                   vx: number, vz: number, rec_at: number, ghost_sent: string?,
                   -- held only while the engine starts (mount): no count on the HUD
                   quiet: boolean?,
                   -- the race it is in or waiting for (races, by track), and
                   -- whether its next start line begins a lap: Space at a line
                   -- and a choice, not driving over it
                   race: number?, armed: boolean?,
                   -- flown along the track by itself (the bullet) for so long
                   bullet: number?,
                   -- stopped at the fast food's menu board or window (drive_thru)
                   food: string?,
                   -- the race (by track) it finished, until that race is over: its
                   -- board and podium are theirs in either room (Sync)
                   fin: number? }
    local function dress_kart(p: number, s: Racer)
        local tint, parts = kart_look(kart_of(s.name))
        -- As a bullet (the power-up): the bullet, and none of the kart's parts.
        local kart = s.driving and (s.bullet or 0) <= 0
        local worn = {}
        for i, m in parts do
            worn[i] = if kart then m else 0
        end
        worn[6] = if kart and tint ~= 0 then KART_MODEL else 0
        for i, m in worn do
            core.player_wear(p, i, m, if m ~= 0 then tint else 0)
        end
        tell(p, `dress {tint} {table.concat(worn, " ")}`)
    end

    local function garage_panel(p: number): string
        return `track_game:garage{p}`
    end

    local function show_garage(p: number, s: Racer)
        local g = kart_of(s.name)
        local panel = garage_panel(p)
        if not core.ui_define(panel, 13.4, 6.9) then
            return
        end
        core.ui_box(panel, 0.2, 0.2, 13.0, 0.7, 40, 44, 56)
        core.ui_label(panel, 0.4, 0.33, "garage -- your kart")
        core.ui_button(panel, "close", 10.8, 0.25, 2.3, 0.6, "close")
        -- A row: what it is, < its value >.
        local function row(y: number, id: string, label: string, value: string)
            core.ui_label(panel, 0.4, y + 0.1, label)
            core.ui_button(panel, `{id}-`, 3.0, y, 0.62, 0.62, "<")
            core.ui_label(panel, 4.5, y + 0.1, value)
            core.ui_button(panel, `{id}+`, 7.4, y, 0.62, 0.62, ">")
        end
        for i, label in PAINTS do
            local d = DYES[g.paint[i]]
            local y = 1.1 + (i - 1) * 0.72
            row(y, `c{i}`, label, if d ~= nil then d[1] else "as made")
            if d ~= nil then
                core.ui_box(panel, 3.75, y + 0.1, 0.5, 0.45, d[2], d[3], d[4])
            end
        end
        for i, part in PARTS do
            local v = g.part[i]
            row(3.46 + (i - 1) * 0.72, `p{i}`, part.label, if v > 0 then part.variants[v] else "standard")
        end
        -- And on the right, the kart as it is now, turning.
        local tint, parts = kart_look(g)
        local pieces = {}
        for _, m in parts do
            if m ~= 0 then
                table.insert(pieces, m)
            end
        end
        core.ui_model(panel, 8.2, 1.1, 5.0, 5.6, KART_MODEL, tint, table.concat(pieces, " "))
        core.ui_show(panel, true, p)
    end

    -- A parked kart as its last driver had it, and not as made: their
    -- garage's words on its cell (meta "kart", kept with the world and thrown
    -- away with the block when somebody gets in), and the cells in a list kept
    -- in storage (some 280 fit in its 4096 bytes; a karting world parks a
    -- handful), so that a player who comes in is told every one. The
    -- player's machine dresses the cell's model (core.cell_look, "look" below).
    -- Read when first wanted and not while the mod loads: the world's
    -- storage is opened after its mods are, and read then it is empty.
    local parked_cells: { [string]: boolean }? = nil   -- "x y z" -> true
    local function parked(): { [string]: boolean }
        if parked_cells == nil then
            local cells = {}
            for _, k in string.split(core.storage_get("parked"), ",") do
                if k ~= "" then cells[k] = true end
            end
            parked_cells = cells
            return cells
        end
        return parked_cells
    end
    local function keep_parked()
        local keys = {}
        for k in parked() do
            table.insert(keys, k)
        end
        core.storage_set("parked", table.concat(keys, ","))
    end
    -- What a player's machine is told about a cell: "look x y z tint pieces...",
    -- tint 0 and no pieces for a kart as made (or none).
    local function look_line(key: string): string
        local c = string.split(key, " ")
        local kept = core.meta_get(tonumber(c[1]) :: number, tonumber(c[2]) :: number, tonumber(c[3]) :: number, "kart")
        if kept == "" then
            return `look {key} 0`
        end
        local tint, parts = kart_look(garage_from(kept))
        local pieces = {}
        for _, m in parts do
            if m ~= 0 then table.insert(pieces, m) end
        end
        return `look {key} {tint} {table.concat(pieces, " ")}`
    end
    local function tell_all(text: string)
        for _, p in core.players() do
            tell(p, text)
        end
    end
    -- Somebody's kart parked at a cell, or gone from it (name nil).
    local function park_look(x: number, y: number, z: number, name: string?)
        local key = `{x} {y} {z}`
        local g = if name ~= nil then kart_of(name) else nil
        local tint, parts = 0, {}
        if g ~= nil then
            tint, parts = kart_look(g)
        end
        local made = tint == 0
        for _, m in parts do
            made = made and m == 0
        end
        if g ~= nil and not made then
            core.meta_set(x, y, z, "kart", garage_words(g))
            parked()[key] = true
        else
            core.meta_set(x, y, z, "kart", "")
            parked()[key] = nil
        end
        keep_parked()
        tell_all(look_line(key))
    end
    -- Every parked kart's look, to a player who has just come in. A cell whose
    -- kart has gone some other way (broken, built over) remembers nothing and
    -- leaves the list.
    local function tell_looks(p: number)
        tell(p, "look reset")
        local gone = false
        local cells = parked()
        for key in cells do
            local c = string.split(key, " ")
            if core.meta_get(tonumber(c[1]) :: number, tonumber(c[2]) :: number, tonumber(c[3]) :: number, "kart") == "" then
                cells[key] = nil
                gone = true
            else
                tell(p, look_line(key))
            end
        end
        if gone then keep_parked() end
    end

    -- A parked kart, by the facing of its cell (0..3): which way its nose
    -- points, and the corner of the cell its middle is drawn at -- a cell draws
    -- a model turned about the cell's own middle, and the kart is authored
    -- about its own, so it stands on a corner. Facing 2 points at +z, the road.
    local NOSE   = { [0] = { 0, -1 }, { -1, 0 }, { 0, 1 }, { 1, 0 } }
    local CORNER = { [0] = { 0, 0 }, { 0, 1 }, { 1, 1 }, { 1, 0 } }

    -- Getting in: the kart parked here IS this body from now on -- it drives,
    -- it is the size of a kart and everybody sees one -- and the block is gone,
    -- because there is one kart and a player is in it. The body goes where
    -- the kart was drawn and faces where it pointed: a player who walked up
    -- from its nose drove off into the bay's back wall before, and the kart
    -- jumped two nodes to where they had stood.
    local function mount(p: number, s: Racer, x: number, y: number, z: number)
        local f = core.get_facing(x, y, z) % 4
        core.set_block(x, y, z, 0)
        park_look(x, y, z, nil)
        core.body_drive(p, KART.accel, KART.brake, KART.turn, KART.drag, KART.width, KART.length)
        core.body_model(p, KART_MODEL)
        core.player_place(p, x + CORNER[f][1], y, z + CORNER[f][2], NOSE[f][1], 0, NOSE[f][2])
        hold(p)
        -- Held while the engine starts (tools/make_kart_sounds.py's start,
        -- 1.6 s): a lap is begun at the start line, not here.
        s.driving, s.held, s.quiet = true, ENGINE_START, true
        s.next, s.lapping, s.off, s.skip, s.laps = 1, false, 0, 0, 0
        s.speeds = `{KART.walk} {KART.sprint} {KART.accel}`   -- what release puts back at zero
        tell(p, "kart 1")
        dress_kart(p, s)
        core.play_sound(SND .. "start", x, y + 0.5, z)
        engine_from[p] = clock + ENGINE_START - 0.2
    end

    -- Parks a kart two nodes to one side of a body: the side it is looking
    -- along last, because the first clear one wins and a player gets out where
    -- there is room. Pointing the way the body was heading, to a quarter turn,
    -- so getting back in does not turn anybody round. False when nothing
    -- around it is clear, which is a kart that does not come back -- said out
    -- loud in the log rather than left.
    local function park(x: number, y: number, z: number, lx: number, lz: number, name: string): boolean
        local n = math.sqrt(lx * lx + lz * lz)
        if n < 0.01 then
            lx, lz = 0, 1
        else
            lx, lz = lx / n, lz / n
        end
        local facing = if math.abs(lx) > math.abs(lz)
            then (if lx > 0 then 3 else 1)
            else (if lz > 0 then 2 else 0)
        local sides = { { -lz, lx }, { lz, -lx }, { -lx, -lz }, { lx, lz } }
        for _, d in sides do
            local cx = math.floor(x + d[1] * 2.5)
            local cz = math.floor(z + d[2] * 2.5)

            -- Down to what holds it up, three nodes at most. A body that
            -- drives stands on four springs, up to 1.07 above the road it is
            -- driving on, and a kart parked from there hangs in the air --
            -- seen in the bay, one node up, after a driver left the world.
            local cy = math.floor(y + 0.1)
            for _ = 1, 3 do
                if core.get_block(cx, cy - 1, cz) ~= 0 then
                    break
                end
                cy -= 1
            end

            if core.get_block(cx, cy, cz) == 0 and core.get_block(cx, cy + 1, cz) == 0 then
                core.set_block(cx, cy, cz, KART_NODE)
                core.set_facing(cx, cy, cz, facing)
                park_look(cx, cy, cz, name)
                return true
            end
        end
        return false
    end

    -- And getting out: a body on foot again, the size of one and drawn as one,
    -- with its kart standing beside it for whoever clicks it next.
    local function dismount(p: number, s: Racer)
        local x, y, z = core.player_pos(p)
        local lx, _, lz = core.player_look(p)
        core.body_drive(p, 0, 0, 0, 0, FOOT.width, 0)
        core.body_movement(p, FOOT.walk, FOOT.sprint, FOOT.fly, FOOT.jump, FOOT.gravity)
        core.body_model(p, ROBOT_MODEL)
        s.driving, s.lapping, s.held, s.armed, s.bullet = false, false, 0, false, 0
        s.items, s.boost, s.star, s.spin, s.slow = {}, 0, 0, 0, 0
        tell(p, "items")
        tell(p, "fx clear")
        if x ~= nil and not park(x, y, z, lx or 0, lz or 0, s.name) then
            core.log(`track_game: nowhere to park {core.player_name(p)}'s kart`)
        end
        tell(p, "kart 0")
        dress_kart(p, s)
    end

    local players: { [number]: Racer } = {}   -- player id -> { x, y, z, track, next, lapping, started, name, held, driving, off, skip,
                         --   and the power-ups below: items, boost, star, spin, slow, speeds }
    local rows_dirty = true   -- the item boxes to be put down again: a track's lines changed
    local bests: { [number]: { [string]: number } } = {}   -- track -> name -> best lap in seconds, of the board and of everyone seen
    for i = 1, #TRACKS do
        bests[i] = {}
    end

    -- ======================================================== a site's circuit
    --
    -- Come by a survival site (mods/keys' keys:level), in the track's room: a
    -- circuit of that site's own, laid by track_core in its slot's square
    -- (track_core:level, answered by track_core:laid with its lines), a kart
    -- on a pad beside its start, and behind the pad the way out, hidden.
    -- Three laps in a row each under the site's time -- its length over
    -- 9 + d metres a second -- are the level done.
    local LEVEL_AT: { [number]: number } = {}     -- slot -> its index in TRACKS
    local level_of: { [number]: { slot: number, d: number, under: number } } = {}
    local function arrive(p: number, slot: number)
        local tr = TRACKS[LEVEL_AT[slot]]
        local sx, sz = tr.sx :: number, tr.sz :: number
        local WALL_ID, BASE_ID = core.node_id("track_core:wall"), core.node_id("track_core:base")
        -- The pad: level, cleared, west of the start line.
        for x = sx - 16, sx - 1 do
            for z = sz - 2, sz + 9 do
                core.set_block(x, 19, z, BASE_ID)
                for y = 20, 25 do core.set_block(x, y, z, 0) end
            end
        end
        core.set_block(sx - 3, 20, sz + 3, core.node_id("track_core:kart"))
        -- The way out: a block of wall with a hole facing +x, behind two
        -- cells of it under a dark lamp (mods/keys).
        for x = sx - 14, sx - 11 do
            for z = sz + 1, sz + 5 do
                for y = 20, 23 do core.set_block(x, y, z, WALL_ID) end
            end
        end
        core.set_block(sx - 12, 20, sz + 3, 0)
        core.set_block(sx - 12, 21, sz + 3, 0)
        core.player_place(p, sx - 6.5, 20, sz + 3.5, 1, 0, 0)
        core.player_spawn(p, sx - 6.5, 20, sz + 3.5, true)
        core.event.emit("keys:start", { player = p, slot = slot, ex = sx - 12, ey = 20, ez = sz + 3 })
        local lv = level_of[p]
        core.notice(p, string.format("Il circuito di questo portale: tre giri di fila sotto %.1f s. Il kart e' qui accanto.",
                                     tr.length :: number / (9 + (if lv then lv.d else 1))))
    end
    local waiting: { [number]: { number } } = {}   -- slot -> players waiting for its circuit
    core.event.on("keys:level", function(ev)
        if INFERNO then return end
        ev.cancel = true
        level_of[ev.player] = { slot = ev.slot, d = ev.d, under = 0 }
        if LEVEL_AT[ev.slot] then
            arrive(ev.player, ev.slot)
        else
            waiting[ev.slot] = waiting[ev.slot] or {}
            table.insert(waiting[ev.slot], ev.player)
            core.event.emit("track_core:level", { slot = ev.slot, d = ev.d, seed = ev.seed })
        end
    end)
    -- Only in the track's own room: the Inferno's has no track_core to answer.
    if not INFERNO then core.event.on("track_core:laid", function(ev)
        local gates: { Gate } = {}
        for axis, at, dir, from, to in string.gmatch(ev.gates, "(%a) (-?%d+) (-?%d+) (-?%d+) (-?%d+)") do
            table.insert(gates, { axis = axis, at = tonumber(at) :: number, dir = tonumber(dir) :: number,
                                  from = tonumber(from) :: number, to = tonumber(to) :: number })
        end
        table.insert(TRACKS, { key = `level{ev.slot}`, gates = gates, level = ev.slot, length = ev.length,
                               sx = ev.x, sz = ev.z })
        LEVEL_AT[ev.slot] = #TRACKS
        bests[#TRACKS] = {}
        core.log(`track_game: slot {ev.slot}'s circuit, {ev.length} m, {#gates} lines`)
        for _, p in waiting[ev.slot] or {} do arrive(p, ev.slot) end
        waiting[ev.slot] = nil
    end) end
    local function level_lap(p: number, ti: number, lap: number)
        local tr, lv = TRACKS[ti], level_of[p]
        if lv == nil or lv.slot ~= tr.level then return end
        local target = tr.length :: number / (9 + lv.d)
        lv.under = if lap < target then lv.under + 1 else 0
        if lv.under >= 3 then
            lv.under = 0
            core.notice(p, "Tre giri sotto il tempo. Dietro la piazzola qualcosa si e' aperto.")
            core.event.emit("keys:cleared", { player = p, slot = tr.level })
        else
            core.notice(p, string.format("Il tempo: %.1f s. Giri di fila sotto: %d di 3.", target, lv.under))
        end
    end

    -- Where a track keeps a thing in the store: the loop under the keys it
    -- always had ("board", "best:<name>"), the others under their own.
    local function stored(i: number, what: string): string
        local k = TRACKS[i].key
        return if k == "" then what else `{what}:{k}`
    end

    -- The fastest few of a track, as "name time name time ...". A name has no
    -- spaces in it (the handshake refuses one that does).
    local function fastest(i: number, many: number?): string
        type Row = { name: string, t: number }
        local rows: { Row } = {}
        for name, t in bests[i] do
            table.insert(rows, { name = name, t = t })
        end
        table.sort(rows, function(a: Row, b: Row) return a.t < b.t end)
        local out = {}
        for i = 1, math.min(many or BOARD, #rows) do
            table.insert(out, string.format("%s %.3f", rows[i].name, rows[i].t))
        end
        return table.concat(out, " ")
    end

    local function board_text(i: number): string
        local f = fastest(i)
        return if f == "" then "board" else `board {f}`
    end

    -- Kept across a restart (core.storage_set): each player's best under
    -- "best:<name>", read when they arrive, and the board under "board", read
    -- once the world file has been. A key a name, so how many players are
    -- remembered is the store's 4 MiB, not what fits in one value.
    local function keep_best(i: number, name: string)
        core.storage_set(`{stored(i, "best")}:{name}`, string.format("%.3f", bests[i][name]))
        core.storage_set(stored(i, "board"), fastest(i))
        -- Everybody's, for /laps: a value holds 4096 bytes, some 150 names.
        core.storage_set(stored(i, "all"), fastest(i, 150))
    end
    core.event.on("core:world_ready", function()
        for _, line in string.split(core.storage_get("areas"), ";") do
            local w = string.split(line, " ")
            if #w == 5 then
                table.insert(AREAS, { x0 = tonumber(w[1]) :: number, z0 = tonumber(w[2]) :: number,
                                      x1 = tonumber(w[3]) :: number, z1 = tonumber(w[4]) :: number,
                                      y = tonumber(w[5]) :: number })
            end
        end
        -- The players' own tracks, as they were left: "customs" lists them,
        -- "n owner" each, and "custom_gates:<n>" holds one's lines, "axis at
        -- dir from to y" each. A world from before there were several had
        -- one, under "custom_gates" and "custom_n", and nobody's.
        local listed = core.storage_get("customs")
        if listed == "" and core.storage_get("custom_gates") ~= "" then
            local n = core.storage_get("custom_n")
            core.storage_set(`custom_gates:{n}`, core.storage_get("custom_gates"))
            listed = `{n} `
            core.storage_set("customs", listed)
            core.storage_set("custom_gates", "")
        end
        for _, item in string.split(listed, ";") do
            local n, owner = string.match(item, "^(%d+) ?(%S*)$")
            if n == nil then
                continue
            end
            local gates: { Gate } = {}
            for _, line in string.split(core.storage_get(`custom_gates:{n}`), ";") do
                local w = string.split(line, " ")
                if #w == 6 then
                    table.insert(gates, { axis = w[1], at = tonumber(w[2]) :: number,
                                          dir = tonumber(w[3]) :: number, from = tonumber(w[4]) :: number,
                                          to = tonumber(w[5]) :: number, y = tonumber(w[6]) })
                end
            end
            if #gates > 0 then
                table.insert(TRACKS, { key = `custom{n}`, custom = true, gates = gates, owner = owner })
                bests[#TRACKS] = {}
            end
        end

        for i = 1, #TRACKS do
            for _, what in { "board", "all" } do
                local w = string.split(core.storage_get(stored(i, what)), " ")
                for k = 1, #w - 1, 2 do
                    local t = tonumber(w[k + 1])
                    if t ~= nil then
                        bests[i][w[k]] = t
                    end
                end
            end
        end

        -- A start line on a track of pieces has nothing to paint: a post
        -- either side of the road and a lit beam over it. A painted track
        -- gets them at every line, and the line on its road.
        local WALL  = core.node_id("track_core:wall")
        local LIGHT = core.node_id("track_core:light")
        local START = core.node_id("track_core:start")
        local MARK  = core.node_id("track_core:mark")
        for i = 2, #TRACKS do
            if TRACKS[i].custom then
                continue
            end
            for k, g in TRACKS[i].gates do
                if k > 1 and not TRACKS[i].paint then
                    break
                end
                if not here(g) then
                    continue
                end
                for w = g.from - 1, g.to + 1 do
                    local x = if g.axis == "x" then g.at else w
                    local z = if g.axis == "x" then w else g.at
                    if w < g.from or w > g.to then
                        for y = GROUND, GROUND + 3 do
                            core.set_block(x, y, z, WALL)
                        end
                    end
                    if TRACKS[i].paint and w >= g.from and w <= g.to then
                        core.set_block(x, GROUND - 1, z, if k == 1 then START else MARK)
                    end
                    core.set_block(x, GROUND + 5, z, LIGHT)
                end
            end
        end
    end)

    -- What a player on track i is told of it: how many checkpoints, their best
    -- on it (-1 for none yet) and its board.
    local function tell_track(p: number, i: number, name: string)
        tell(p, `ready {#TRACKS[i].gates - 1}`)
        local b = bests[i][name]
        tell(p, if b ~= nil then string.format("best %.3f", b) else "best -1")
        tell(p, board_text(i))
    end

    -- Everybody lapping track i (or on none yet, for the loop's).
    local function tell_track_riders(i: number, text: string)
        for p, s in players do
            if (s.track or 1) == i then
                tell(p, text)
            end
        end
    end

    -- ------------------------------------------------ a player's own track
    --
    -- A right click on a road with track_core's start line tool puts a start
    -- line across it there, and with the checkpoint tool the next checkpoint:
    -- across the road as far as it goes each way (twelve at most), counted
    -- when crossed AWAY from whoever clicked, as a piece runs away from whoever
    -- put it down. A white beam over the start, a yellow one over each
    -- checkpoint. The same tool on its own line takes it away -- the start
    -- line, the whole track. One track of these on a server, kept in the store.
    local BEAM_START = core.node_id("track_core:start")
    local BEAM_MARK  = core.node_id("track_core:mark")

    -- Road in the column at (x, z), about as high as y: a bank's edges stand
    -- up to four over its middle.
    -- `strict`: the paddock's earth, which a lap may cross, is not road.
    local PADDOCK = core.node_id("track_core:paddock")
    local function road_at(x: number, y: number, z: number, strict: boolean?): boolean
        for by = y + 4, y - 4, -1 do
            local b = core.get_block(x, by, z)
            if ROAD[b or 0] == true and not (strict and b == PADDOCK) then
                return true
            end
        end
        return false
    end

    local function beam(g: Gate, id: number, on: boolean)
        local gy = g.y :: number
        for w = g.from, g.to do
            local x = if g.axis == "x" then g.at else w
            local z = if g.axis == "x" then w else g.at
            local now = core.get_block(x, gy + 5, z)
            if on and now == 0 then
                core.set_block(x, gy + 5, z, id)
            elseif not on and now == id then
                core.set_block(x, gy + 5, z, 0)
            end
        end
    end

    local function gate_from(p: number, x: number, y: number, z: number): Gate
        local px, _, pz = core.player_pos(p)
        local dx, dz = x + 0.5 - (px or x), z + 0.5 - (pz or z)
        local g: Gate = if math.abs(dx) >= math.abs(dz)
            then { axis = "x", at = x, dir = if dx >= 0 then 1 else -1, from = z, to = z, y = y + 1 }
            else { axis = "z", at = z, dir = if dz >= 0 then 1 else -1, from = x, to = x, y = y + 1 }
        local function on(w: number): boolean
            return if g.axis == "x" then road_at(x, y, w, true) else road_at(w, y, z, true)
        end
        local w0 = g.from
        -- Across the road it is on, not the paddock's: on the paddock, which
        -- is all open ground, as wide as the loop's road.
        if not on(w0) then
            g.from, g.to = w0 - 3, w0 + 3
            return g
        end
        while g.from > w0 - 12 and on(g.from - 1) do
            g.from -= 1
        end
        while g.to < w0 + 12 and on(g.to + 1) do
            g.to += 1
        end
        return g
    end

    -- How many tracks of their own a player may have at once.
    local OWN_TRACKS = 8

    -- Track ti's lines changed: kept, and whoever was lapping it starts again
    -- from its start line. A track with no lines left is gone (it stays in
    -- TRACKS, empty, so the others keep their places).
    local function custom_changed(ti: number)
        local list = {}
        for _, tr in TRACKS do
            if tr.custom and #tr.gates > 0 then
                table.insert(list, `{string.sub(tr.key, 7)} {tr.owner or ""}`)
            end
        end
        core.storage_set("customs", table.concat(list, ";"))
        local tr  = TRACKS[ti]
        local out = {}
        for _, g in tr.gates do
            table.insert(out, `{g.axis} {g.at} {g.dir} {g.from} {g.to} {g.y}`)
        end
        core.storage_set(`custom_gates:{string.sub(tr.key, 7)}`, table.concat(out, ";"))
        rows_dirty = true
        for q, s in players do
            if s.track == ti then
                s.next, s.lapping = 1, false
                if #tr.gates == 0 then
                    s.track = nil
                end
                tell_track(q, s.track or 1, s.name)
            end
        end
    end

    -- The track a player puts checkpoints on: the last of their own they
    -- put a start line down for, or nobody's (a world's one from before).
    local function own_track(name: string): number?
        local found = nil
        for i, tr in TRACKS do
            if tr.custom and #tr.gates > 0 and (tr.owner == name or tr.owner == "") then
                found = i
            end
        end
        return found
    end

    core.event.on("core:used", function(ev)
        local start = ev.held == "track_core:start_line"
        -- A kart is got into whatever is in hand.
        if (not start and ev.held ~= "track_core:checkpoint") or ev.id == KART_NODE then
            return
        end
        ev.cancel = true
        local name = core.player_name(ev.player)

        -- On a line of a track of pieces: taken away, by whoever put it down.
        for ti, tr in TRACKS do
            if not tr.custom then
                continue
            end
            for k, g in tr.gates do
                local a = if g.axis == "x" then ev.x else ev.z
                local w = if g.axis == "x" then ev.z else ev.x
                if (k == 1) == start and math.abs(a - g.at) <= 1 and w >= g.from and w <= g.to then
                    if tr.owner ~= "" and tr.owner ~= name then
                        core.chat(ev.player, `That line is {tr.owner}'s`)
                        return
                    end
                    if start then
                        for j, h in tr.gates do
                            beam(h, if j == 1 then BEAM_START else BEAM_MARK, false)
                        end
                        tr.gates = {}
                        core.chat(ev.player, "Start line taken away, and the track with it")
                    else
                        beam(g, BEAM_MARK, false)
                        table.remove(tr.gates, k)
                        core.chat(ev.player, `Checkpoint {k - 1} taken away`)
                    end
                    custom_changed(ti)
                    return
                end
            end
        end

        if not road_at(ev.x, ev.y, ev.z) then
            core.chat(ev.player, "A line goes across a road: click the road")
            return
        end
        local mine = own_track(name)
        if not start and mine == nil then
            core.chat(ev.player, "Put the start line down first")
            return
        end
        local g = gate_from(ev.player, ev.x, ev.y, ev.z)
        if start then
            local have = 0
            for _, tr in TRACKS do
                if tr.custom and #tr.gates > 0 and tr.owner == name then
                    have += 1
                end
            end
            if have >= OWN_TRACKS then
                core.chat(ev.player, `You have {OWN_TRACKS} tracks: take a start line away first`)
                return
            end
            -- A new start line is a new track: a board of its own.
            local n = (tonumber(core.storage_get("custom_n")) or 0) + 1
            core.storage_set("custom_n", `{n}`)
            table.insert(TRACKS, { key = `custom{n}`, custom = true, gates = { g }, owner = name })
            bests[#TRACKS] = {}
            beam(g, BEAM_START, true)
            core.chat(ev.player, `Start line down, {g.to - g.from + 1} wide`)
            custom_changed(#TRACKS)
        else
            local tr = TRACKS[mine :: number]
            table.insert(tr.gates, g)
            beam(g, BEAM_MARK, true)
            core.chat(ev.player, `Checkpoint {#tr.gates - 1} down, {g.to - g.from + 1} wide`)
            custom_changed(mine :: number)
        end
    end)

    -- The off-road tool: a right click on the ground is one corner of an area,
    -- the next the opposite one (at most 256 a side). A lit post, two high,
    -- stands at each of its four corners. A click inside an area, with no
    -- corner waiting, takes that area away.
    local AREA_POST = core.node_id("track_core:light")
    local MAX_AREA  = 256
    local corner: { [number]: { x: number, z: number } } = {}   -- player -> { x, z } of the first corner

    local function posts(a: Area, on: boolean)
        for _, c in { { a.x0, a.z0 }, { a.x1, a.z0 }, { a.x0, a.z1 }, { a.x1, a.z1 } } do
            for y = a.y, a.y + 1 do
                local now = core.get_block(c[1], y, c[2])
                if on and now == 0 then
                    core.set_block(c[1], y, c[2], AREA_POST)
                elseif not on and now == AREA_POST then
                    core.set_block(c[1], y, c[2], 0)
                end
            end
        end
    end

    local function save_areas()
        local out = {}
        for _, a in AREAS do
            table.insert(out, `{a.x0} {a.z0} {a.x1} {a.z1} {a.y}`)
        end
        core.storage_set("areas", table.concat(out, ";"))
    end

    core.event.on("core:used", function(ev)
        if ev.held ~= "track_core:offroad" or ev.id == KART_NODE then
            return
        end
        ev.cancel = true
        local c = corner[ev.player]
        if c == nil then
            for i, a in AREAS do
                if ev.x >= a.x0 and ev.x <= a.x1 and ev.z >= a.z0 and ev.z <= a.z1 then
                    posts(a, false)
                    table.remove(AREAS, i)
                    save_areas()
                    core.chat(ev.player, "Off-road area taken away")
                    return
                end
            end
            corner[ev.player] = { x = ev.x, z = ev.z }
            core.chat(ev.player, "First corner of an off-road area: now click the opposite one")
            return
        end
        corner[ev.player] = nil
        local a = { x0 = math.min(c.x, ev.x), z0 = math.min(c.z, ev.z),
                    x1 = math.max(c.x, ev.x), z1 = math.max(c.z, ev.z), y = ev.y + 1 }
        if a.x1 - a.x0 >= MAX_AREA or a.z1 - a.z0 >= MAX_AREA then
            core.chat(ev.player, `An off-road area is at most {MAX_AREA} a side: start again`)
            return
        end
        table.insert(AREAS, a)
        posts(a, true)
        save_areas()
        core.chat(ev.player, `Off-road area {a.x1 - a.x0 + 1} by {a.z1 - a.z0 + 1}: a kart on a lap may drive there`)
    end)

    -- A right click on a parked kart, which is how you get in. Claimed, or the
    -- same click would also build whatever is in hand on top of it.
    -- Before mods/hunger (-5), which takes a right click with food in hand
    -- as eating it: with the fast food's burger in hand a kart could not be
    -- got into (2026-12-01).
    core.event.on("core:used", -10, function(ev)
        local s = players[ev.player]
        if ev.id ~= KART_NODE or KART_NODE == 0 or s == nil or s.driving then
            return
        end
        ev.cancel = true
        mount(ev.player, s, ev.x, ev.y, ev.z)
    end)

    -- R: back to the last line crossed, the way stunt racers' respawn is. Two
    -- nodes past it, in the middle of the road, standing and facing the way
    -- the lap runs, with the clock still going; before the first lap has
    -- started, three nodes short of the start line, so it is still crossed.
    local function respawn_at(s: Racer): (number, number, number, number, number)
        local gates = TRACKS[s.track or 1].gates
        local g = gates[1]
        local past = -3
        if s.lapping then
            g = gates[(s.next - 2) % #gates + 1]
            past = 2
        end
        local mid  = (g.from + g.to + 1) / 2
        local line = g.at + 0.5 + g.dir * past
        if g.axis == "x" then
            return line, mid, g.dir, 0, g.y or GROUND
        end
        return mid, line, 0, g.dir, g.y or GROUND
    end

    respawn = function(p: number)
        local s = players[p]
        if s == nil or not s.driving or s.held > 0 then
            return
        end
        local x, z, lx, lz, y = respawn_at(s)
        local gates = TRACKS[s.track or 1].gates
        if s.lapping and not here(gates[(s.next - 2) % #gates + 1]) then
            -- The last line crossed is in the other room: the nearest road
            -- here, the way the kart is looking.
            local px, py, pz = core.player_pos(p)
            local rx, rz, ry = road_near(px or 0, py or GROUND, pz or 0)
            if rx == nil or rz == nil then
                return
            end
            local vx, _, vz = core.player_look(p)
            x, z, y, lx, lz = rx, rz, ry or GROUND, vx or 0, vz or 1
        end
        core.player_place(p, x, y, z, lx, 0, lz)
        -- Not a run across anything: the step it is judged by goes from where
        -- the kart was to where it is put, and the claims in flight still come
        -- from the old place for a moment.
        s.skip, s.off = 3, 0
        core.log(string.format("track_game: %s back to %.1f %.1f", s.name, x, z))
    end

    get_out = function(p: number)
        local s = players[p]
        if s ~= nil and s.driving and s.held <= 0 then
            dismount(p, s)
        end
    end

    -- ------------------------------------------------------------ power-ups
    --
    -- As kart racers have them: rows of item boxes across the road, one row
    -- a little past every line of every track, and a kart that drives through
    -- one gets a power-up at random, used with the left click. A box comes
    -- back a few seconds after it is taken. What is dropped and thrown is the
    -- mod's own entities, seen by everybody (core.ecs.visible) in the models
    -- of track_core. The server decides everything; the player's machine is
    -- told what they hold and what happened to them, and draws it.
    --
    -- In the Inferno's room too: inferno_track registers the same models
    -- (linked from track_core) and its side of the Inferno track has its rows.
    local BOX_MODEL = core.model_id("track_core:item_box")
    local MODELS: { [string]: number } = { banana = core.model_id("track_core:banana"), shell = core.model_id("track_core:shell_green"),
                     homing = core.model_id("track_core:shell_red"), blue = core.model_id("track_core:shell_blue") }
    local ITEMS_HERE = BOX_MODEL ~= 0
    local BOX, THING = "track_game:box", "track_game:thing"
    core.ecs.component(BOX, { "row" })
    core.ecs.component(THING, { "t" })

    -- What a box gives, and how often: the more a power-up does, the rarer.
    -- As kart racers have it, by the order of the race (race_order, below):
    -- the leader is given what defends a lead -- bananas and green shells --
    -- and never a star or the lightning, the last what catches up -- the
    -- triple boost, the homing shell, the star, the lightning -- and those
    -- between are given odds between the two. A kart lapping alone (a time
    -- trial) gets the first column, as everybody did before there was an
    -- order.
    --                                  alone first last
    local ROLL: { { any } } = { { "boost",  20, 20, 10 }, { "boost3", 9,  2, 18 }, { "banana", 20, 35,  4 },
                                { "shell",  18, 28,  6 }, { "homing", 12, 5, 18 }, { "ink",    10,  6, 12 },
                                { "star",    6,  0, 16 }, { "bolt",    5, 0, 12 },
                                -- the blue shell, for the leader, rare and from behind;
                                -- the bullet, flown along the track by itself, for the last
                                { "blue",    0,  0, 6 }, { "bullet",  0, 0, 10 } }
    local USES: { [string]: number } = { boost3 = 3 }
    local HOLD = 2   -- power-ups a kart carries: the first is used, the second waits

    -- What a player holds, told whole: "items" and then "<what>:<uses>:<roulette
    -- seconds left>" for each, the one used next first.
    local function tell_items(p: number, s: Racer)
        local out = { "items" }
        for _, it in s.items do
            table.insert(out, string.format("%s:%d:%.2f", it.what, it.uses, math.max(0, it.ready - clock)))
        end
        tell(p, table.concat(out, " "))
    end

    local BOX_BACK   = 4       -- seconds before a taken box is there again
    local BOX_REACH  = 1.6     -- how near a kart's middle takes one
    local BOOST      = 1.2     -- seconds of a boost
    local STAR       = 7       -- seconds of a star
    local SPIN       = 0.9     -- seconds a hit kart spins on the spot
    local SLOW       = 4       -- seconds the lightning leaves the others slow
    local INK        = 4       -- seconds of ink on the others' screens
    local SHELL      = 30      -- m/s: faster than a kart flat out
    local SHELL_LIFE = 6
    local BLUE_SPEED = 34     -- m/s, the blue shell over the track for the leader
    local BLUE_LIFE  = 25
    local BLAST      = 4.5    -- nodes round where it bursts that it hits
    local BULLET     = 3.5    -- seconds flown along the track as a bullet
    local BULLET_SPEED = 33
    local HIT        = 1.3     -- how near a kart's middle a banana or shell hits
    local BANANAS    = 24      -- the most on the road at once; the oldest goes

    type Box = { x: number, z: number, gy: number?, y: (number | false)?, id: number?, back: number, placed: boolean? }
    -- `track`: the owner's track when it was used; it touches only karts on that one.
    type Thing = { kind: string, vx: number, vz: number, t: number, owner: number, bounces: number, target: number?,
                   track: number?, bot: any? }
    local boxes: { Box } = {}   -- { x, z, gy, y, id, back } a box; y nil until its road is found, false for none
    local things: { [number]: Thing } = {}   -- entity id -> { kind, vx, vz, t, owner, target, bounces }
    local peels: { number } = {}   -- the bananas' ids, oldest first
    -- A banana or shell at x y z on track `track`, thrown by `owner` `age`
    -- seconds ago: whether it hit a driver bot (races, below, sets it).
    local bot_hit: (number, number, number, number?, number, number) -> boolean = function(_, _, _, _, _, _)
        return false
    end
    -- Where a blue shell's target is now: a player by id or a bot's kart
    -- (races set it for bots). And the leader it flies for on track `ti`.
    local leader_of: (number?, string) -> (number?, any?) = function(_, _) return nil, nil end
    local bot_place: (any) -> (number?, number?, number?) = function(_) return nil, nil, nil end
    -- A blue shell bursting at x y z on `track`: everybody near is hit (races
    -- add the bots), and everybody here sees it.
    local blast_bots: (number?, number, number, number) -> () = function(_, _, _, _) end
    -- Along a track's line from x z, `dist` metres on: where and which way
    -- (races, which keep the lines), or nil where the line is a loop's.
    local rail: (number, number, number, number) -> (number?, number?, number?, number?) = function(_, _, _, _)
        return nil, nil, nil, nil
    end

    -- And a player's lightning, on the bots of the race they are in.
    local bot_bolt: (number?, string) -> () = function(_, _) end

    -- A race on the Inferno track in its two rooms (sync.luau).
    local Sync = require("@self/sync")

    -- Karts the lightning struck, for everybody's machine to draw (zaps_step):
    -- "p<id>" a player, "b<id>" a bot's kart by its entity, and when. A bolt
    -- out of the sky at first, then static crackling round it while it is slow.
    local zapped: { [string]: number } = {}
    local zaps_every, zaps_were = 0, false
    local function zaps_step(dt: number)
        zaps_every -= dt
        if zaps_every > 0 then return end
        zaps_every = 0.1
        local parts = {}
        for key, since in zapped do
            local age = clock - since
            if age > SLOW then
                zapped[key] = nil
                continue
            end
            local id = tonumber(string.sub(key, 2)) :: number
            local x: number?, y: number, z: number = nil, 0, 0
            if string.sub(key, 1, 1) == "p" then
                x, y, z = core.player_pos(id)
            else
                local pose = core.craft.pose(id)
                if pose ~= nil then x, y, z = pose.x, pose.y, pose.z end
            end
            if x ~= nil then table.insert(parts, string.format("%.2f %.2f %.2f %.2f", x, y, z, age)) end
        end
        if #parts == 0 and not zaps_were then return end
        zaps_were = #parts > 0
        local text = "zaps " .. table.concat(parts, ";")
        for _, q in core.players() do tell(q, text) end
    end

    -- How high the road is at (x, z), within three of `gy`: its top, or nil
    -- where there is something else there, or nothing yet.
    local FILL_ID = core.node_id("track_core:piece_fill")
    local function road_top(x: number, z: number, gy: number): number?
        for by = gy + 3, gy - 3, -1 do
            local b = core.get_block(x, by, z)
            if b ~= 0 then
                if ROAD[b or 0] ~= true then
                    return nil
                end
                return if b == FILL_ID then by + core.get_facing(x, by, z) / 10
                       elseif PIECE[b or 0] then by + 0.3 else by + 1
            end
        end
        return nil
    end
    -- What a thing on the road stands on: the first thing under it, three down
    -- at most, or nil in the air.
    local function ground(x: number, y: number, z: number): number?
        local bx, bz = math.floor(x), math.floor(z)
        for by = math.floor(y + 0.5), math.floor(y) - 3, -1 do
            local b = core.get_block(bx, by, bz)
            if b ~= 0 then
                return if b == FILL_ID then by + core.get_facing(bx, by, bz) / 10
                       elseif PIECE[b or 0] then by + 0.3 else by + 1
            end
        end
        return nil
    end

    -- A row ten nodes past each line, as many boxes as fit three apart, two
    -- at least and five at most.
    local function lay_rows()
        rows_dirty = false
        for _, b in boxes do
            if b.id then core.ecs.kill(b.id) end
        end
        boxes = {}
        for _, tr in TRACKS do
            for _, g in tr.gates do
                if not here(g) then
                    continue
                end
                local wide = g.to - g.from + 1
                -- three on a road 8 wide: with two, at 2 and 6 across, a bot
                -- on the middle line (the Inferno track's) went between them
                -- and never had a power-up there (2026-12-06)
                local n = math.clamp((wide + 1) // 3, 2, 5)
                local a = g.at + 0.5 + g.dir * 10
                for k = 0, n - 1 do
                    local w = g.from + wide * (k + 0.5) / n
                    local x, z = if g.axis == "x" then a else w, if g.axis == "x" then w else a
                    table.insert(boxes, { x = x, z = z, gy = (g.y or GROUND) - 1, back = 0 })
                end
            end
        end
        -- And the ones players put down with the item box tool (below).
        for _, line in string.split(core.storage_get("item_boxes"), ";") do
            local w = string.split(line, " ")
            if #w == 3 then
                table.insert(boxes, { x = tonumber(w[1]) :: number, y = tonumber(w[2]) :: number, z = tonumber(w[3]) :: number,
                                      back = 0, placed = true })
            end
        end
    end
    -- Laid again once the store has been read, with the boxes kept there.
    core.event.on("core:world_ready", function()
        rows_dirty = true
    end)

    -- The item box tool (track_core): a right click on a road puts an item
    -- box over the cell clicked, for a track of pieces somebody built; the
    -- same click on the road under one of these takes it away. The rows past
    -- the lines are there anyway. Kept in the store, "x y z" each.
    local function save_boxes()
        local out = {}
        for _, b in boxes do
            if b.placed then
                table.insert(out, string.format("%.1f %.2f %.1f", b.x, b.y :: number, b.z))
            end
        end
        core.storage_set("item_boxes", table.concat(out, ";"))
    end
    core.event.on("core:used", function(ev)
        if ev.held ~= "track_core:box_tool" or ev.id == KART_NODE then
            return
        end
        ev.cancel = true
        if not ITEMS_HERE then
            core.chat(ev.player, "No item boxes in this world")
            return
        end
        local x, z = ev.x + 0.5, ev.z + 0.5
        for i, b in boxes do
            if b.placed and math.abs(b.x - x) < 1 and math.abs(b.z - z) < 1 and math.abs(b.y :: number - ev.y) < 4 then
                if b.id then core.ecs.kill(b.id) end
                table.remove(boxes, i)
                save_boxes()
                core.chat(ev.player, "Item box taken away")
                return
            end
        end
        local y = road_top(ev.x, ev.z, ev.y)
        if y == nil then
            core.chat(ev.player, "An item box goes on a road: click the road")
            return
        end
        table.insert(boxes, { x = x, y = y, z = z, back = 0, placed = true })
        save_boxes()
        core.chat(ev.player, "Item box down")
    end)

    -- ------------------------------------------------ shortcut portals
    --
    -- A pair of portals across the road (the portal tool): the first click
    -- the mouth a kart drives into, the second the one it comes out of, each
    -- as wide as the road (gate_from) and four high, its front towards the
    -- kart coming in, and out along the road. A lap's lines are not crossed
    -- by the jump (it moves more than 20 at once), so a shortcut past a
    -- checkpoint leaves the lap to be driven again. Kept in the store,
    -- "axis at dir from to y" twice a pair; opened again once the world has
    -- openings (core.portal_open says -1 until then).
    type Mouth = { g: Gate, id: number }
    local pairs_: { { Mouth } } = {}       -- each pair: in, out (out missing while half put down)
    -- The portal track's own pair (track_core), opened as the tool's are and
    -- neither kept in the store nor taken away by the tool: in across the
    -- finger's left lane going south, out across the way back's going north.
    local PORTAL_TRACK: { Mouth } = {
        { g = { axis = "z", at = -150, dir = -1, from = -16, to = -9, y = GROUND }, id = -1 },
        { g = { axis = "z", at = -142, dir = 1,  from = 24,  to = 31, y = GROUND }, id = -1 },
    }
    local PORTAL_H = 2                       -- half the height
    local function open_mouth(m: Mouth, front: number): boolean
        local g = m.g
        local x = if g.axis == "x" then g.at + 0.5 else (g.from + g.to + 1) / 2
        local z = if g.axis == "x" then (g.from + g.to + 1) / 2 else g.at + 0.5
        m.id = core.portal_open(x, g.y :: number + PORTAL_H, z, if g.axis == "x" then 1 else 0, front, 0,
                                (g.to - g.from + 1) / 2, PORTAL_H)
        return m.id >= 0
    end
    local function open_pair(pr: { Mouth }): boolean
        -- Into the first from behind it, out of the second along the road.
        if pr[1].id < 0 and not open_mouth(pr[1], -pr[1].g.dir) then return false end
        if pr[2] == nil then
            core.portal_link(pr[1].id, -1)   -- unlinked it would lead to its id xor 1: somebody else's
            return true
        end
        if pr[2].id < 0 and not open_mouth(pr[2], pr[2].g.dir) then return false end
        core.portal_link(pr[1].id, pr[2].id)
        return true
    end
    local function shut(m: Mouth?)
        if m and m.id >= 0 then
            local g = m.g
            local x = if g.axis == "x" then g.at + 0.5 else (g.from + g.to + 1) / 2
            local z = if g.axis == "x" then (g.from + g.to + 1) / 2 else g.at + 0.5
            core.portal_close(x, g.y :: number + PORTAL_H, z)
            m.id = -1
        end
    end
    local function save_portals()
        local out = {}
        for _, pr in pairs_ do
            for _, m in pr do
                local g = m.g
                table.insert(out, `{g.axis} {g.at} {g.dir} {g.from} {g.to} {g.y}`)
            end
        end
        core.storage_set("portals", table.concat(out, ";"))
    end
    local portals_waiting = false
    core.event.on("core:world_ready", function()
        local mouths: { Mouth } = {}
        for _, line in string.split(core.storage_get("portals"), ";") do
            local w = string.split(line, " ")
            if #w == 6 then
                table.insert(mouths, { g = { axis = w[1], at = tonumber(w[2]) :: number, dir = tonumber(w[3]) :: number,
                                             from = tonumber(w[4]) :: number, to = tonumber(w[5]) :: number,
                                             y = tonumber(w[6]) }, id = -1 })
            end
        end
        for k = 1, #mouths, 2 do
            table.insert(pairs_, { mouths[k], mouths[k + 1] })
        end
        portals_waiting = true   -- the portal track's pair at least
    end)
    core.event.on("core:tick", function(_)
        if not portals_waiting then return end
        portals_waiting = false
        for _, pr in pairs_ do
            if not open_pair(pr) then portals_waiting = true end
        end
        if not INFERNO and not open_pair(PORTAL_TRACK) then portals_waiting = true end
    end)
    core.event.on("core:used", function(ev)
        if ev.held ~= "track_core:portal_tool" or ev.id == KART_NODE then
            return
        end
        ev.cancel = true
        for i, pr in pairs_ do
            for _, m in pr do
                local g = m.g
                local a = if g.axis == "x" then ev.x else ev.z
                local w = if g.axis == "x" then ev.z else ev.x
                if math.abs(a - g.at) <= 1 and w >= g.from and w <= g.to and math.abs(ev.y + 1 - (g.y :: number)) <= 4 then
                    shut(pr[1])
                    shut(pr[2])
                    table.remove(pairs_, i)
                    save_portals()
                    core.chat(ev.player, "Portals taken away")
                    return
                end
            end
        end
        if not road_at(ev.x, ev.y, ev.z) then
            core.chat(ev.player, "A portal goes across a road: click the road")
            return
        end
        local m: Mouth = { g = gate_from(ev.player, ev.x, ev.y, ev.z), id = -1 }
        local last = pairs_[#pairs_]
        if last and last[2] == nil then
            last[2] = m
            if not open_pair(last) then portals_waiting = true end
            core.chat(ev.player, "Exit portal down: a kart driving into the first comes out here")
        else
            table.insert(pairs_, { m })
            if not open_pair(pairs_[#pairs_]) then portals_waiting = true end
            core.chat(ev.player, "Entry portal down: now click the road where it comes out")
        end
        save_portals()
    end)

    -- The boxes not down yet, once the ground under them is there: put down,
    -- or given up on where it is not road.
    local boxes_said = 0
    local function find_rows()
        local down = 0
        for _, b in boxes do
            if b.id then down += 1 end
        end
        if down ~= boxes_said then
            boxes_said = down
            core.log(`track_game: {down} of {#boxes} item boxes down`)
        end
        for _, b in boxes do
            if b.y == nil and core.loaded(math.floor(b.x), b.gy :: number, math.floor(b.z)) then
                local top = road_top(math.floor(b.x), math.floor(b.z), b.gy :: number)
                b.y = top or false
            end
            if b.y and b.id == nil then
                local id = core.ecs.spawn(BOX, b.x, b.y, b.z)
                b.id = id
                if id then
                    core.ecs.visible(id, true)
                    core.ecs.model(id, BOX_MODEL)
                end
            end
        end
    end

    -- How fast a kart may go now, from what is on it: put on the body only
    -- when it changes, since new numbers build the chassis again.
    local function speeds(p: number, s: Racer)
        if not s.driving or s.held > 0 then
            return
        end
        local walk, sprint, accel = KART.walk, KART.sprint, KART.accel
        if s.spin > 0 then
            walk, sprint = 0, 0
        else
            if s.star > 0 then sprint, accel = 30, 40 end
            if s.boost > 0 then sprint, accel = 34, 60 end
            if s.slow > 0 and s.star <= 0 then sprint = math.min(sprint, 14) end
        end
        local key = `{walk} {sprint} {accel}`
        if key == s.speeds then
            return
        end
        local was_accel = tonumber(string.split(s.speeds or "", " ")[3])
        s.speeds = key
        core.body_movement(p, walk, sprint, 0, KART.jump, KART.gravity, KART.rise)
        if was_accel ~= accel then
            core.body_drive(p, accel, KART.brake, KART.turn, KART.drag, KART.width, KART.length)
        end
    end

    -- Hit by a banana, a shell, a star or the lightning: the kart stops and
    -- spins round once where it is. A star is hit by nothing.
    -- Power-ups stay on the track they were used on: a kart is on the track
    -- whose start line it crossed last, and one that crossed none is on none.
    local function same_track(ti: number?, s: Racer): boolean
        return ti ~= nil and s.track == ti
    end

    local function hit(p: number, s: Racer, why: string)
        if s.star > 0 or (s.bullet or 0) > 0 or s.spin > 0 or not s.driving or s.held > 0 then
            return
        end
        local lx, _, lz = core.player_look(p)
        s.spin, s.boost, s.yaw = SPIN, 0, math.atan2(lx or 0, lz or 1)
        tell(p, `fx spin {SPIN}`)
        local x, y, z = core.player_pos(p)
        if x then core.play_sound(SND .. "spin", x, y + 1, z) end
        core.log(`track_game: {s.name} hit by {why}`)
    end

    local function drivers(): { [number]: Racer }
        local out = {}
        for p, s in players do
            if s.driving and s.held <= 0 then
                out[p] = s
            end
        end
        return out
    end

    -- The order of the race: everybody on a lap of the same track, by how far
    -- round they are -- whole laps since they got in, then the lines crossed
    -- on this one, then how near the next line is -- the leader first. Each
    -- player's place in it and how many are in it go on their Racer, and to
    -- their machine when they change ("pos place of", "pos 0 0" for none).
    -- ponytail: per room; on the Inferno track those in the other room are
    -- not counted until they come back.
    local function race_order(on: { [number]: Racer })
        local by: { [number]: { { p: number, ahead: number } } } = {}
        for p, s in on do
            local ti = s.track
            if ti ~= nil and s.lapping and s.race == nil then
                local gates = TRACKS[ti].gates
                local g = gates[s.next]
                local passed = if s.next == 1 then #gates else s.next - 1
                local left = 0
                if g ~= nil and here(g) then
                    local x, _, z = core.player_pos(p)
                    if x ~= nil then
                        left = math.abs((if g.axis == "x" then x else z) - (g.at + 0.5))
                    end
                end
                by[ti] = by[ti] or {}
                -- A line is worth more than any distance on a track.
                table.insert(by[ti], { p = p, ahead = (s.laps * #gates + passed) * 100000 - left })
            end
        end
        local place: { [number]: { number } } = {}
        for _, list in by do
            table.sort(list, function(a: { p: number, ahead: number }, b: { p: number, ahead: number }): boolean
                return a.ahead > b.ahead
            end)
            for i, e in list do
                place[e.p] = { i, #list }
            end
        end
        for p, s in on do
            if s.race ~= nil then continue end   -- a race's places are race_step's
            local pl = place[p] or { 0, 0 }
            if pl[1] ~= s.place or pl[2] ~= s.of then
                s.place, s.of = pl[1], pl[2]
                tell(p, `pos {pl[1]} {pl[2]}`)
            end
        end
    end

    local function remove(id: number)
        things[id] = nil
        core.ecs.kill(id)
        for i, b in peels do
            if b == id then
                table.remove(peels, i)
                break
            end
        end
    end

    local function spawn_thing(kind: string, x: number, y: number, z: number, owner: number): number?
        local id = core.ecs.spawn(THING, x, y, z)
        if id == nil then
            return nil
        end
        core.ecs.visible(id, true)
        core.ecs.model(id, MODELS[kind])
        local o = players[owner]
        things[id] = { kind = kind, vx = 0, vz = 0, t = 0, owner = owner, bounces = 0, track = o and o.track }
        return id
    end

    use_item = function(p: number, back: boolean)
        local s = players[p]
        local first = s and s.items[1]
        if not ITEMS_HERE or s == nil or first == nil or not s.driving or s.held > 0 or s.spin > 0
                or clock < first.ready then
            return
        end
        local item = first.what
        first.uses -= 1
        if first.uses <= 0 then
            table.remove(s.items, 1)
        end
        tell_items(p, s)

        local x, y, z = core.player_pos(p)
        local lx, _, lz = core.player_look(p)
        if x == nil or lx == nil then
            return
        end
        local n = math.max(math.sqrt(lx * lx + lz * lz), 0.01)
        lx, lz = lx / n, lz / n

        if item == "boost" or item == "boost3" then
            s.boost = BOOST
            tell(p, `fx boost {BOOST}`)
            core.play_sound(SND .. "boost", x, y + 1, z)
        elseif item == "star" then
            s.star = STAR
            tell(p, `fx star {STAR}`)
            core.play_sound(SND .. "star", x, y + 1, z)
        elseif item == "bolt" or item == "ink" then
            tell(p, `fx {item}go {s.name}`)
            Sync.emit(s.race, item, s.name)
            for q, o in players do
                if q ~= p and o.driving and same_track(s.track, o) then
                    tell(q, `fx {item}go {s.name}`)
                    if item == "bolt" then
                        if o.star <= 0 then
                            hit(q, o, `{s.name}'s lightning`)
                            o.slow = SLOW
                            zapped[`p{q}`] = clock
                            tell(q, `fx slow {SLOW}`)
                        end
                    else
                        tell(q, `fx ink {INK}`)
                        local qx, qy, qz = core.player_pos(q)
                        if qx then core.play_sound(SND .. "ink", qx, qy + 1, qz) end
                    end
                end
            end
            if item == "bolt" then
                core.play_sound(SND .. "bolt", x, y + 2, z)
                bot_bolt(s.race, `{s.name}'s lightning`)
            end
        elseif item == "bullet" then
            s.bullet = BULLET
            tell(p, `fx bullet {BULLET}`)
            core.body_model(p, BULLET_MODEL)
            dress_kart(p, s)
            core.play_sound(SND .. "boost", x, y + 1, z)
        elseif item == "blue" then
            core.play_sound(SND .. "throw", x, y + 1, z)
            -- The leader in the other room: it goes over, out of the mouth there.
            local far = Sync.far_leader(s.race, s.name)
            local id = if far == nil then spawn_thing("blue", x, y + 2, z, p) else nil
            if far ~= nil then Sync.emit(s.race, "blue", s.name, far) end
            if id then
                local t = things[id] :: Thing
                local tp, tb = leader_of(s.track, s.name)
                t.target, t.bot = tp, tb
            end
        elseif item == "banana" then
            core.play_sound(SND .. "throw", x, y + 1, z)
            local bx, bz = x - lx * 2.2, z - lz * 2.2
            local id = spawn_thing("banana", bx, ground(bx, y + 0.5, bz) or y, bz, p)
            if id then
                table.insert(peels, id)
                if #peels > BANANAS then
                    remove(peels[1])
                end
            end
        else
            -- A shell, ahead or (S held) behind. A red one picks the nearest
            -- kart ahead of the one that throws it, and steers for it.
            local d = if back then -1 else 1
            core.play_sound(SND .. "throw", x, y + 1, z)
            local sx, sz = x + lx * 2.0 * d, z + lz * 2.0 * d
            local id = spawn_thing(item, sx, ground(sx, y + 0.5, sz) or y, sz, p)
            if id then
                local t = things[id] :: Thing
                t.vx, t.vz = lx * SHELL * d, lz * SHELL * d
                if item == "homing" and not back then
                    local best = 100 * 100
                    for q, o in drivers() do
                        local qx, _, qz = core.player_pos(q)
                        if q ~= p and qx ~= nil and same_track(s.track, o) then
                            local dx, dz = qx - x, qz - z
                            local d2 = dx * dx + dz * dz
                            if d2 < best and dx * lx + dz * lz > 0 then
                                best, t.target = d2, q
                            end
                        end
                    end
                end
            end
        end
        core.log(`track_game: {s.name} used {item}`)
    end

    -- A power-up's weight for a kart `place` of `of` in the race (1 the
    -- leader), or lapping alone (of 1).
    local function weight(r: { any }, place: number, of: number): number
        if of <= 1 then
            return r[2]
        end
        local f = (place - 1) / (of - 1)   -- 0 the leader, 1 the last
        return r[3] + (r[4] - r[3]) * f
    end

    -- A bullet only where a track has a line to fly along, all in this room
    -- (not the Inferno's, half in the other): elsewhere a triple boost.
    local function fit_item(what: string, ti: number?): string
        if what ~= "bullet" then return what end
        local tr = if ti ~= nil then TRACKS[ti] else nil
        if tr == nil or tr.line == nil or tr.key == "inferno" then return "boost3" end
        return what
    end

    local function roll(place: number, of: number): string
        local sum = 0
        for _, r in ROLL do sum += weight(r, place, of) end
        local k = math.random() * sum
        for _, r in ROLL do
            k -= weight(r, place, of)
            if k <= 0 then return r[1] end
        end
        return ROLL[1][1]
    end

    local find_every = 0
    local function items_step(dt: number)
        if not ITEMS_HERE then
            return
        end
        if rows_dirty then
            lay_rows()
        end
        find_every -= dt
        if find_every <= 0 then
            find_every = 1
            find_rows()
        end

        -- The boxes turn, and come back after they are taken.
        local yaw = clock * 1.5
        for _, b in boxes do
            if b.id then
                if b.back > 0 then
                    b.back -= dt
                    if b.back <= 0 then
                        core.ecs.set(b.id, "y", b.y :: number)
                    end
                end
                core.ecs.set(b.id, "yaw", yaw)
            end
        end

        local on = drivers()
        race_order(on)
        for p, s in on do
            local x, y, z = core.player_pos(p)
            if x == nil then
                continue
            end
            -- What is on the kart runs out.
            s.boost = math.max(0, s.boost - dt)
            s.star  = math.max(0, s.star - dt)
            s.slow  = math.max(0, s.slow - dt)
            if s.spin > 0 then
                -- Round once on the spot, a quarter of a turn more each
                -- fraction of SPIN, and facing the way it was at the end.
                s.spin = math.max(0, s.spin - dt)
                local a = s.yaw :: number + 2 * math.pi * (1 - s.spin / SPIN)
                core.player_place(p, x, y, z, math.sin(a), 0, math.cos(a))
                s.skip = math.max(s.skip, 2)
            end
            speeds(p, s)

            -- A bullet: flown along the track's line by itself, past
            -- everything in its way, until its time is out or the line comes
            -- to a loop (rail says nil), put back on the road at its speed.
            if (s.bullet or 0) > 0 and s.track ~= nil then
                s.bullet = (s.bullet :: number) - dt
                local nx, ny, nz, yaw = rail(s.track, x, z, BULLET_SPEED * dt)
                if nx == nil or (s.bullet :: number) <= 0 then
                    -- Out of it at its speed, the way it was flying.
                    core.log(string.format("track_game: %s's bullet over at %.1f %.1f (%s)", s.name, x, z,
                                           if nx == nil then "a loop or no line" else "its time"))
                    s.bullet = 0
                    tell(p, "fx bullet 0")
                    core.body_model(p, KART_MODEL)
                    dress_kart(p, s)
                    local lx, _, lz = core.player_look(p)
                    if lx ~= nil then
                        -- 16 m/s an axis at most (core.player_launch).
                        local k = 16 / math.max(math.abs(lx :: number), math.abs(lz :: number), 1e-3)
                        core.player_launch(p, (lx :: number) * k, 0, (lz :: number) * k, 0.5)
                    end
                else
                    -- A step of a metre or two a tick: the lines it flies over
                    -- are crossed as when driven (no skip).
                    local gy = ground(nx, y + 2, nz :: number) or y
                    core.player_place(p, nx, gy, nz :: number, math.sin(yaw :: number), 0, -math.cos(yaw :: number))
                    s.vx, s.vz = math.sin(yaw :: number) * BULLET_SPEED, -math.cos(yaw :: number) * BULLET_SPEED
                end
            end

            -- Through a box: a power-up, if the kart has none.
            for _, b in boxes do
                if b.id and b.back <= 0 and (b.x - x) ^ 2 + (b.z - z) ^ 2 < BOX_REACH ^ 2
                        and math.abs(b.y :: number - y) < 2.5 then
                    b.back = BOX_BACK
                    core.ecs.set(b.id, "y", b.y :: number - 40)   -- out of sight at once; hidden would take seconds
                    if #s.items < HOLD then
                        local what = fit_item(roll(s.place, s.of), s.track)
                        core.log(`track_game: {s.name} took a box at {s.place} of {s.of}: {what}`)
                        -- Ready once the roulette has turned on the player's screen.
                        table.insert(s.items, { what = what, uses = USES[what] or 1, ready = clock + 1 })
                        tell_items(p, s)
                        core.play_sound(SND .. "box", x, y + 1, z)   -- tools/make_powerup_sounds.py
                        core.play_sound(SND .. "rattle", x, y + 1, z)
                    end
                end
            end

            -- A star knocks whoever it touches.
            if s.star > 0 then
                for q, o in on do
                    local qx, qy, qz = core.player_pos(q)
                    if q ~= p and qx ~= nil and same_track(s.track, o) and (qx - x) ^ 2 + (qz - z) ^ 2 < 2.2 ^ 2
                            and math.abs(qy - y) < 2 then
                        hit(q, o, `{s.name}'s star`)
                    end
                end
            end
        end

        -- Shells fly, and bananas wait. Either hits the first kart it meets,
        -- and a shell takes a banana with it.
        for id, t in things do
            local x, y, z = core.ecs.get(id, "x"), core.ecs.get(id, "y") :: number, core.ecs.get(id, "z") :: number
            if x == nil then
                things[id] = nil
                continue
            end
            t.t += dt
            if t.kind == "blue" then
                -- Over the track for its target, high enough to clear the
                -- walls, whatever is in its way; down onto it, and burst.
                local tx: number?, ty: number, tz: number = nil, 0, 0
                if t.bot ~= nil then
                    tx, ty, tz = bot_place(t.bot)
                elseif t.target ~= nil then
                    tx, ty, tz = core.player_pos(t.target)
                end
                if tx == nil or t.t > BLUE_LIFE then
                    remove(id)
                    continue
                end
                local dx, dz = tx - x, (tz :: number) - z
                local d = math.sqrt(dx * dx + dz * dz)
                local step = BLUE_SPEED * dt
                local want_y = (ty :: number) + (if d < 6 then 0.5 else 4)
                if d <= math.max(step, 1.2) then
                    -- Burst: everybody near it hit, and a flash for all to see.
                    for q, o in on do
                        local qx, qy, qz = core.player_pos(q)
                        if qx ~= nil and (qx - tx) ^ 2 + (qz - (tz :: number)) ^ 2 < BLAST * BLAST and math.abs(qy - (ty :: number)) < 3 then
                            hit(q, o, "the blue shell")
                        end
                    end
                    blast_bots(t.track, tx, ty :: number, tz :: number)
                    core.play_sound(SND .. "blast", tx, (ty :: number) + 1, tz :: number)
                    for _, q in core.players() do tell(q, string.format("boom %.2f %.2f %.2f", tx, ty :: number, tz :: number)) end
                    remove(id)
                    continue
                end
                x, z = x + dx / d * step, z + dz / d * step
                y += math.clamp(want_y - y, -12 * dt, 12 * dt)
                core.ecs.set(id, "x", x)
                core.ecs.set(id, "y", y)
                core.ecs.set(id, "z", z)
                core.ecs.set(id, "yaw", math.atan2(dx, -dz))
                continue
            end
            if t.kind ~= "banana" then
                if t.t > SHELL_LIFE then
                    remove(id)
                    continue
                end
                local target = if t.target and on[t.target] then t.target else nil
                if target then
                    -- Turned towards it, five radians a second at most.
                    local qx, _, qz = core.player_pos(target)
                    if qx ~= nil then
                        local want = math.atan2(qx - x, qz - z)
                        local have = math.atan2(t.vx, t.vz)
                        local turn = (want - have + math.pi) % (2 * math.pi) - math.pi
                        have += math.clamp(turn, -5 * dt, 5 * dt)
                        t.vx, t.vz = math.sin(have) * SHELL, math.cos(have) * SHELL
                    end
                end
                local step = SHELL * dt
                local bx, _, bz = core.raycast(x, y + 0.35, z, t.vx / SHELL, 0, t.vz / SHELL, step + 0.3)
                if bx ~= nil then
                    -- Off the wall it met, along the side it met it on.
                    t.bounces += 1
                    if target or t.bounces > 5 then
                        remove(id)
                        continue
                    end
                    if bx ~= math.floor(x) then t.vx = -t.vx end
                    if bz ~= math.floor(z) then t.vz = -t.vz end
                else
                    x, z = x + t.vx * dt, z + t.vz * dt
                    local gy = ground(x, y, z)
                    y = if gy ~= nil then gy else y - 10 * dt
                    if y < GROUND - 16 then
                        remove(id)
                        continue
                    end
                    core.ecs.set(id, "x", x)
                    core.ecs.set(id, "y", y)
                    core.ecs.set(id, "z", z)
                    core.ecs.set(id, "yaw", t.t * 12)
                end
            end
            local gone = false
            for q, o in on do
                local qx, qy, qz = core.player_pos(q)
                if qx ~= nil and same_track(t.track, o) and (qx - x) ^ 2 + (qz - z) ^ 2 < HIT * HIT and math.abs(qy - y) < 2
                        and not (q == t.owner and t.t < 0.6) then
                    hit(q, o, if t.kind == "banana" then "a banana" else "a shell")
                    gone = true
                    break
                end
            end
            if not gone and bot_hit(x, y, z, t.track, t.owner, t.t) then
                gone = true
            end
            if not gone and t.kind ~= "banana" then
                for other, u in things do
                    if other ~= id and u.kind == "banana" and u.track == t.track then
                        local ox, oz = core.ecs.get(other, "x"), core.ecs.get(other, "z") :: number
                        if ox ~= nil and (ox - x) ^ 2 + (oz - z) ^ 2 < 1 then
                            remove(other)
                            gone = true
                            break
                        end
                    end
                end
            end
            if gone then
                remove(id)
            end
        end
    end

    -- ------------------------------------------------------------ ghosts
    --
    -- As time trials have it: a see-through kart that drives the track's
    -- record lap beside you, started with your lap, so you see where you
    -- gain and lose on it. Every lap is recorded here as it is driven -- where
    -- the kart is and which way it points, ten times a second, by the time
    -- since its line -- and one that beats the track's board is kept in the
    -- store as its ghost. The player's machine is sent the ghost of the
    -- track it laps and draws it (the half below).
    --
    -- On the Inferno track the ghost is the ENGINEER's (ENGINEER, the time
    -- the key's trial asks you to beat): the record's line, paced to finish
    -- on that time -- beat it and you beat the trial's lap.
    --
    -- And in two rooms: each room records and keeps the part of a lap driven
    -- in it. The room with the start line knows a record when the lap ends,
    -- and says so in the shared store ("ghost:<track>"); the other keeps its
    -- part of each driver's last lap (`pending`) until it reads that, and
    -- then keeps it too.
    local GHOST_EVERY = 0.1   -- seconds between two places recorded
    local GHOST_CHUNK = 80    -- places in one value of the store (4096 bytes at most, 48 a place)
    local GHOST_SEND  = 10    -- places in one message to a player's machine: up to 48 bytes each, of 512
    type Rec = { track: number, last: number, samples: { string }, own: string? }
    type Ghost = { name: string, lap: number, samples: { string } }
    local ghosts: { [number]: Ghost | false } = {}   -- track -> its ghost here, false for none
    local rec: { [string]: Rec } = {}       -- name -> this room's part of the lap they drive
    local pending: { [string]: Rec } = {}   -- name -> its part of their last lap, gone on

    local function spans(ti: number): boolean
        for _, g in TRACKS[ti].gates do
            if not here(g) then return true end
        end
        return false
    end

    -- A ghost in the store under `base`: "name lap n" there, its places in
    -- n values after it (base:1 .. base:n).
    local function read_ghost(base: string): Ghost | false
        local head = string.split(core.storage_get(base), " ")
        local n = tonumber(head[3]) or 0
        local samples = {}
        for k = 1, n do
            for _, line in string.split(core.storage_get(`{base}:{k}`), ";") do
                if line ~= "" then table.insert(samples, line) end
            end
        end
        return if #samples > 0 then { name = head[1], lap = tonumber(head[2]) or 0, samples = samples } else false
    end
    local function write_ghost(base: string, name: string, lap: number, samples: { string })
        local n = 0
        for k = 1, #samples, GHOST_CHUNK do
            n += 1
            core.storage_set(`{base}:{n}`, table.concat(samples, ";", k, math.min(k + GHOST_CHUNK - 1, #samples)))
        end
        -- A shorter lap than the one before: its places past n are left
        -- behind, unread, until the store is cleared.
        core.storage_set(base, string.format("%s %.3f %d", name, lap, n))
    end

    -- A track's ghost, read from the store the first time it is wanted.
    local function ghost_of(ti: number): Ghost?
        local g = ghosts[ti]
        if g == nil then
            g = read_ghost(stored(ti, "ghost"))
            ghosts[ti] = g
        end
        return if g then g else nil
    end

    -- Each player's own best lap as a ghost too (`/ghost mine`, `/ghost
    -- NAME`), under "ghost@<name>" of the track, for the last OWN_KEPT
    -- players to better theirs on it: about 10 KB a lap of 30 s, so six
    -- tracks of them stay well inside the store's 4 MiB. ponytail: only a
    -- track that lies in this room; one that spans two would need each
    -- room's part kept and joined, as the record's is.
    local OWN_KEPT = 30
    local own: { [string]: Ghost | false } = {}   -- "<track> <name>" -> their ghost, false for none
    local function own_ghost(ti: number, name: string): Ghost?
        local key = `{ti} {name}`
        if own[key] == nil then
            own[key] = read_ghost(`{stored(ti, "ghost")}@{name}`)
        end
        local g = own[key]
        return if g then g else nil
    end
    local function keep_own(ti: number, name: string, lap: number, samples: { string })
        write_ghost(`{stored(ti, "ghost")}@{name}`, name, lap, samples)
        own[`{ti} {name}`] = { name = name, lap = lap, samples = samples }
        core.log(string.format("track_game: %s's own ghost on %s, %.3f s, %d places here", name,
                               if TRACKS[ti].key == "" then "the loop" else TRACKS[ti].key, lap, #samples))
        local names: { string } = {}
        for _, n in string.split(core.storage_get(stored(ti, "ghosts")), " ") do
            if n ~= "" and n ~= name then table.insert(names, n) end
        end
        table.insert(names, name)
        while #names > OWN_KEPT do
            local gone = table.remove(names, 1) :: string
            core.storage_set(`{stored(ti, "ghost")}@{gone}`, "")
            own[`{ti} {gone}`] = false
        end
        core.storage_set(stored(ti, "ghosts"), table.concat(names, " "))
    end

    local function keep_ghost(ti: number, name: string, lap: number, samples: { string })
        write_ghost(stored(ti, "ghost"), name, lap, samples)
        ghosts[ti] = { name = name, lap = lap, samples = samples }
        core.log(string.format("track_game: %s's %.3f s is the ghost of %s, %d places here", name, lap,
                               if TRACKS[ti].key == "" then "the loop" else TRACKS[ti].key, #samples))
    end

    -- Where a kart on a lap is now, into its lap's record.
    local function record(p: number, s: Racer)
        if clock - s.rec_at < GHOST_EVERY or s.track == nil then
            return
        end
        local x, y, z = core.player_pos(p)
        local lx, _, lz = core.player_look(p)
        if x == nil or lx == nil then
            return
        end
        s.rec_at = clock
        local t = clock - s.started
        local r = rec[s.name]
        -- Another track, or time gone back: another lap.
        if r == nil or r.track ~= s.track or t < r.last then
            r = { track = s.track :: number, last = t, samples = {} } :: Rec
            rec[s.name] = r
        end
        r.last = t
        -- And how the chassis sat (pitch, roll), the place being its model's
        -- bottom as the client draws a kart: a ghost tips as the kart did.
        local pitch, roll, bx, by, bz = core.player_tilt(p)
        if pitch ~= nil then
            x, y, z = x + (bx :: number), y + (by :: number), z + (bz :: number)
        end
        table.insert(r.samples, string.format("%.2f %.1f %.2f %.1f %.2f %.2f %.2f", t, x, y, z,
            math.atan2(lx, lz), pitch or 0, roll or 0))
    end

    -- A lap finished, before the board hears of it: a record is the ghost
    -- now, when this room recorded it from its start.
    local function lap_done(ti: number, name: string, lap: number)
        local r = rec[name]
        rec[name] = nil
        local first = r and tonumber(string.split(r.samples[1] or "", " ")[1])
        if r == nil or r.track ~= ti or first == nil or first > 1 then
            return
        end
        local mine = bests[ti][name]
        -- A better lap, or any lap while their best has no ghost (a best
        -- from before ghosts were kept, or lost with the store).
        if mine == nil or lap < mine or own_ghost(ti, name) == nil then
            keep_own(ti, name, lap, r.samples)
            if spans(ti) then
                core.shared_storage_set(`ghost@{TRACKS[ti].key}:{name}`, string.format("%.3f", lap))
            end
        end
        for _, t in bests[ti] do
            if t <= lap then return end
        end
        keep_ghost(ti, name, lap, r.samples)
        if spans(ti) then
            core.shared_storage_set(`ghost:{TRACKS[ti].key}`, string.format("%s %.3f", name, lap))
        end
    end

    -- The other room's part: a record said by the room with the start line.
    local said: { [number]: string } = {}
    local ghost_every = 0
    local function ghosts_step(dt: number)
        ghost_every -= dt
        if ghost_every > 0 then
            return
        end
        ghost_every = 1
        for ti, tr in TRACKS do
            if #tr.gates == 0 or here(tr.gates[1]) or not spans(ti) then
                continue
            end
            -- A driver's own best said by the start line's room: this
            -- room's part of it is the one left here (`own` is what the key
            -- said when it was left, so an older best is not taken for it).
            for name, r in pending do
                if r.track == ti then
                    local v = core.shared_storage_get(`ghost@{tr.key}:{name}`)
                    if v ~= "" and v ~= r.own then
                        r.own = v
                        keep_own(ti, name, tonumber(v) or 0, r.samples)
                    end
                end
            end
            local now = core.shared_storage_get(`ghost:{tr.key}`)
            if now ~= said[ti] then
                said[ti] = now
                local w = string.split(now, " ")
                local r = pending[w[1]]
                if r ~= nil and r.track == ti then
                    pending[w[1]] = nil
                    keep_ghost(ti, w[1], tonumber(w[2]) or 0, r.samples)
                end
            end
        end
    end

    -- A driver's machine, told the ghost of the track it laps when that
    -- changes: "ghost off", or "ghost <name> <lap> <pace> <tint>" and the
    -- places in "gh" lines after it. The pace is how much faster than the
    -- record the ghost goes: 1, or on the Inferno track the engineer's.
    -- Which ghost a player races (/ghost): "record" (the track's, as it
    -- always was), "mine", a player's name, or "off". Kept by name.
    local ghost_pick: { [string]: string } = {}
    local function pick_of(name: string): string
        if ghost_pick[name] == nil then
            local v = core.storage_get(`ghostpick:{name}`)
            ghost_pick[name] = if v == "" then "record" else v
        end
        return ghost_pick[name]
    end
    local function send_ghost(p: number, s: Racer)
        local pick = pick_of(s.name)
        local g = nil
        if s.driving and s.track ~= nil and pick ~= "off" then
            g = if pick == "record" then ghost_of(s.track)
                elseif pick == "mine" then own_ghost(s.track, s.name)
                else own_ghost(s.track, pick)
        end
        if g == nil then
            if s.ghost_sent ~= nil and s.ghost_sent ~= "off" then
                tell(p, "ghost off")
            end
            s.ghost_sent = "off"
            return
        end
        local ti = s.track :: number
        local name, pace, tint = g.name, 1, 0
        -- The engineer only while the trial is still to win (engineer_lap's
        -- test): with the key, the record at its own pace.
        if TRACKS[ti].key == "inferno" and pick == "record"
            and not (core.bag_count(p, "keys:pista") > 0 and beat[s.name] == nil) then
            name, pace = "engineer", g.lap / (beat[s.name] or ENGINEER)
        else
            tint = kart_look(kart_of(g.name))
        end
        local head = string.format("ghost %s %.3f %.4f %d", name, g.lap, pace, tint)
        if head == s.ghost_sent then
            return
        end
        s.ghost_sent = head
        tell(p, head)
        for k = 1, #g.samples, GHOST_SEND do
            tell(p, "gh " .. table.concat(g.samples, ";", k, math.min(k + GHOST_SEND - 1, #g.samples)))
        end
    end

    -- ------------------------------------------------------------ bumps
    --
    -- Two karts do not meet in the engine: each is a chassis of its own,
    -- stepped on its own machine and copied on the server. So the server
    -- looks: two karts closer than a kart's width are pushed apart along
    -- the line between them, each as hard as they were closing (and a
    -- little more, so two at a standstill come apart too), the push onto
    -- their speed (core.player_launch's `add`). Once in a while for a pair,
    -- the push being a round trip away.
    local BUMP_REACH = 1.9    -- metres between their middles
    local BUMP_MIN   = 2      -- m/s between the two, at the least (a 3 knocked six karts off the ring's first corner)
    local BUMP_MAX   = 12
    local BUMP_AGAIN = 0.4    -- seconds before the same two bump again
    local bumped: { [string]: number } = {}   -- "p q" -> when
    -- Every kart that bumps here: the players driving, and (bot_karts, set
    -- by the races below) the bots racing in this room.
    type Kart = { key: string, name: string, p: number?, bot: any?, x: number, y: number, z: number,
                  vx: number, vy: number, vz: number, fx: number, fy: number, fz: number, tilted: boolean }
    local bot_karts: () -> { Kart } = function() return {} end
    local bot_bumped: (any, number, number, number) -> () = function(_, _, _, _) end

    -- Two karts that touch push each other apart, each by half of how hard
    -- they met (at least BUMP_MIN between them): a player who runs into a bot
    -- moves it as much as it moves them. Up a loop, on a wall or a bank --
    -- either kart tipped -- along the road only, never sideways: a push
    -- across it threw karts off the loops when they bunched there, and off
    -- the ring's banks.
    local function bumps(_dt: number)
        local all: { Kart } = {}
        for p, s in drivers() do
            local x, y, z = core.player_pos(p)
            local lx, ly, lz = core.player_look(p)
            local pitch, roll = core.player_tilt(p)
            if x ~= nil and lx ~= nil then
                table.insert(all, { key = `p{p}`, name = s.name, p = p, x = x, y = y, z = z,
                                    vx = s.vx, vy = 0, vz = s.vz, fx = lx, fy = ly or 0, fz = lz,
                                    tilted = pitch ~= nil and (math.abs(pitch) > 0.3 or math.abs(roll :: number) > 0.35) })
            end
        end
        for _, k in bot_karts() do table.insert(all, k) end
        for i = 1, #all do
            for j = i + 1, #all do
                local a, b = all[i], all[j]
                local key = `{a.key} {b.key}`
                if bumped[key] ~= nil and clock - bumped[key] < BUMP_AGAIN then continue end
                local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
                local tilted = a.tilted or b.tilted
                if not tilted and math.abs(dy) > 1.2 then continue end
                local d = math.sqrt(dx * dx + dz * dz + (if tilted then dy * dy else 0))
                if d >= BUMP_REACH + 0.6 then continue end
                local nx, ny, nz
                if tilted then
                    if d >= BUMP_REACH then continue end
                    -- Along the road: the way the kart behind points.
                    local f = math.sqrt(a.fx * a.fx + a.fy * a.fy + a.fz * a.fz)
                    nx, ny, nz = a.fx / f, a.fy / f, a.fz / f
                    if dx * nx + dy * ny + dz * nz < 0 then nx, ny, nz = -nx, -ny, -nz end
                else
                    -- As two karts touch: in a's frame, side by side closer
                    -- than a kart's width, nose to tail closer than its
                    -- length; pushed along the way they overlap least.
                    local fl = math.max(math.sqrt(a.fx * a.fx + a.fz * a.fz), 1e-3)
                    local fx, fz = a.fx / fl, a.fz / fl
                    local along, side = dx * fx + dz * fz, -dx * fz + dz * fx
                    local over_side, over_long = KART.width - math.abs(side), KART.length - math.abs(along)
                    if over_side <= 0 or over_long <= 0 then continue end
                    if over_side < over_long then
                        local sg = if side >= 0 then 1 else -1
                        nx, ny, nz = -fz * sg, 0, fx * sg
                    else
                        local sg = if along >= 0 then 1 else -1
                        nx, ny, nz = fx * sg, 0, fz * sg
                    end
                end
                local closing = (a.vx - b.vx) * nx + (a.vy - b.vy) * ny + (a.vz - b.vz) * nz
                local half = math.clamp(BUMP_MIN + 0.5 * math.max(0, closing), BUMP_MIN, BUMP_MAX) / 2
                for k, who in { a, b } do
                    local sgn = if k == 1 then -1 else 1
                    local vx, vy, vz = nx * half * sgn, ny * half * sgn, nz * half * sgn
                    if who.p ~= nil then
                        core.player_launch(who.p, vx, vy, vz, 0.5, true)
                    else
                        bot_bumped(who.bot, vx, vy, vz)
                    end
                end
                bumped[key] = clock
                core.play_sound(SND .. "bump", (a.x + b.x) / 2, a.y + 0.5, (a.z + b.z) / 2)
                core.log(string.format("track_game: %s and %s bump, %.1f apart, %.1f m/s each%s", a.name, b.name, d,
                                       half, if tilted then ", along the road" else ""))
            end
        end
    end

    -- ------------------------------------------------------------- races
    --
    -- A lap no longer starts by driving over a start line: at the line a
    -- driver presses Space (the client's key_space, "line") and picks --
    --
    --   * on their own: put on the line, a count of three, and laps timed as
    --     before, one after another, until they get out or pick again;
    --   * a race against driver bots, or one with whoever else is waiting at
    --     that line: everybody put on the grid behind it in a random order, a
    --     count of three, then RACE_LAPS laps from a standing start, places on
    --     the HUD and the order of the finish at the end.
    --
    -- A race with players starts when everybody waiting has said they are
    -- ready, two at least. Bots race only on a track with a `line` (they
    -- follow it) all in this room: the Inferno track's other half is the
    -- Inferno's room, which a bot cannot drive into. One race a track.
    local RACE_LAPS = 3
    -- How long the others have once somebody has finished: then the race is
    -- over, and whoever is still driving is placed by how far they got. With
    -- none, one racer left parked on the track held it for ever, and nobody
    -- could start another there.
    local RACE_AFTER_FIRST = 60
    local RACE_BOTS = 5            -- a grid of six with the player
    local BOT = "track_game:bot"
    core.ecs.component(BOT, { "track_bot" })   -- a field name no other component has

    type Bot = { id: number, driver: number?, n: number, name: string, path: { { number } }, point: number,
                 next: number, laps: number, lapping: boolean, x: number, z: number, was_x: number,
                 was_z: number, checked: number, stuck: boolean, backing: number, flat_y: number,
                 top_seen: boolean, done: number?, off: number, since_point: number,
                 put_at: number, back: number, engine: Motor?, speed: number,
                 -- power-ups: the one it carries, its uses and when it goes;
                 -- spinning from a hit, a star's time, and its place
                 item: string?, uses: number, use_at: number, spin: number, star: number, place: number,
                 slow: number?, bullet: number?,
                 -- how fast it goes flat out and its paint, kept for the other
                 -- room; on the Inferno track, and gone into the Inferno
                 top: number, paint: number, inferno: boolean?, away: boolean?,
                 -- bumped: the wheel held as it was until then, its line tried again after
                 bumped_until: number?,
                 -- its track's road two lanes wide (14 or more across its start line)
                 wide: boolean? }
    type Member = { ready: boolean }
    type Race = { ti: number, mode: string, state: string, members: { [number]: Member }, bots: { Bot },
                  go: number, order: { { name: string, t: number } }, ended: number?, sent: number,
                  -- members gone into the other room, by name, and since when
                  away: { [string]: number },
                  -- the podium's figures and karts once it is over (Pod.show)
                  podium: { number }?,
                  -- players still driving when RACE_AFTER_FIRST ran out
                  late: { { name: string, run: number, lap: number } }?,
                  -- in the other room when it ended, by name and since when: the
                  -- podium waits for them (race_back); until when it is watched
                  gone: { [string]: number }?, view_until: number?,
                  -- the board once over ("results" rows), for those coming back
                  board: string? }
    local races: { [number]: Race } = {}
    local BOT_NAMES = { "Ada", "Brugo", "Cleo", "Dario", "Elsa", "Fosco", "Gilda", "Ivo" }

    -- The Inferno track's mouths (track_core's A and D in this room, at x
    -- -23.5; inferno_track's B and C in the Inferno, at -139.5): a bot driven
    -- into A goes over to the Inferno's room as a player's kart does, by the
    -- shared store ("track_bot:<track>:<n>", relay_step there), and comes back
    -- out of D. z the same on both sides.
    local FRAME_TRACK, FRAME_INFERNO = -23.5, -139.5
    local A_Z, D_Z = { -8, 0 }, { -32, -24 }   -- A's and B's road across, C's and D's
    local function bot_key(ti: number, n: number): string
        return `track_bot:{ti}:{n}`
    end
    -- A bot's state for the other room: how it goes, where across, its laps
    -- and lines, its point on the line, its paint and top speed, its name.
    local function bot_state(b: Bot, pose: any): string
        return string.format("%.2f %.2f %.2f %d %d %d %d %d %.3f %s %s %d", math.max(pose.speed, 0), pose.y, pose.z,
                             b.laps, b.next, if b.lapping then 1 else 0, b.point, b.paint, b.top, b.name,
                             b.item or "-", b.uses)
    end
    -- (And its power-up, its last two words: Sync.bot_item.)


    -- A track's `line` as points, each { x, z, loop } (1 for a loop's top).
    local function track_name(ti: number): string
        local k = TRACKS[ti].key
        return if k == "" then "loop" else k
    end

    local lines: { [number]: { { number } } } = {}   -- line_of's, by track, kept (from_line, rail)
    local function line_of(ti: number): { { number } }
        local out = {}
        local line = TRACKS[ti].line
        if line == nil then return out end
        for _, pt in string.split(line, ";") do
            local x, z, bang = string.match(pt, "^(-?[%d%.]+),(-?[%d%.]+)(!?)$")
            if x ~= nil then
                table.insert(out, { tonumber(x) :: number, tonumber(z) :: number, if bang == "!" then 1 else 0 })
            end
        end
        return out
    end

    -- Every gate of the track in this room: what a bot can lap.
    local function all_here(ti: number): boolean
        for _, g in TRACKS[ti].gates do
            if not here(g) then return false end
        end
        return #TRACKS[ti].gates > 0
    end

    local line_here = start_line_at

    -- Where the k-th place of the grid is (1 at the front): rows of two, four
    -- nodes apart from three behind the line, at a third and two thirds of
    -- the road across. x, y, z and the way it faces.
    local function grid_slot(ti: number, k: number): (number, number, number, number, number)
        local g = TRACKS[ti].gates[1]
        local row, col = (k - 1) // 2, (k - 1) % 2
        local along = g.at + 0.5 - g.dir * (3 + 4 * row)
        local width = g.to + 1 - g.from
        local across = g.from + width * (if col == 0 then 0.3 else 0.7)
        local y = g.y or GROUND
        if g.axis == "x" then
            return along, y, across, g.dir, 0
        end
        return across, y, along, 0, g.dir
    end

    local function race_panel(p: number): string
        return `track_game:race{p}`
    end

    local function close_menu(p: number)
        core.ui_show(race_panel(p), false, p)
    end

    -- The menu at a start line: on one's own, against the bots, or with the
    -- players waiting -- or, waiting in one, who is and who is ready.
    local function show_menu(p: number, ti: number)
        local panel = race_panel(p)
        local r = races[ti]
        if not core.ui_define(panel, 9.0, 6.4) then return end
        core.ui_box(panel, 0.2, 0.2, 8.6, 0.7, 40, 44, 56)
        core.ui_label(panel, 0.4, 0.33, `start line -- {track_name(ti)}`)
        core.ui_button(panel, "close", 6.5, 0.25, 2.3, 0.6, "close")
        if r ~= nil and r.state == "lobby" and r.members[p] ~= nil then
            core.ui_label(panel, 0.4, 1.1, `A race of {RACE_LAPS} laps: it starts when everybody is ready`)
            local y = 1.8
            for q, m in r.members do
                core.ui_label(panel, 0.6, y, `{core.player_name(q)}{if m.ready then "   ready" else "   waiting"}`)
                y += 0.55
            end
            core.ui_button(panel, "ready", 0.5, 5.4, 3.8, 0.7, if r.members[p].ready then "not ready" else "ready")
            core.ui_button(panel, "leave", 4.7, 5.4, 3.8, 0.7, "leave")
        else
            core.ui_button(panel, "solo", 0.5, 1.2, 8.0, 0.8, "lap on your own")
            if r ~= nil and r.state ~= "lobby" then
                core.ui_label(panel, 0.6, 2.4, "A race is on on this track: wait for it to end")
            else
                local bots = TRACKS[ti].line ~= nil and (all_here(ti) or TRACKS[ti].key == "inferno")
                if bots then
                    core.ui_button(panel, "bots", 0.5, 2.3, 8.0, 0.8, `race against the bots ({RACE_LAPS} laps)`)
                end
                core.ui_button(panel, "wait", 0.5, if bots then 3.4 else 2.3, 8.0, 0.8,
                               `race with other players ({RACE_LAPS} laps)`)
            end
        end
        core.ui_show(panel, true, p)
    end

    -- A driver put on a place and held for the count: the kart stopped there,
    -- no line crossed on the way (skip), the next lap begun when it goes over
    -- the start line (armed).
    local function line_up(p: number, s: Racer, ti: number, x: number, y: number, z: number, lx: number, lz: number)
        core.player_place(p, x, y, z, lx, 0, lz)
        hold(p)
        s.held, s.quiet = COUNTDOWN, nil
        s.track, s.next, s.lapping, s.laps, s.alt, s.skip = ti, 1, false, 0, nil, 3
        s.armed, s.fin = true, nil
        tell_track(p, ti, s.name)
        tell(p, `count {COUNTDOWN}`)
    end

    local function solo(p: number, s: Racer, ti: number)
        local g = TRACKS[ti].gates[1]
        local mid = (g.from + g.to + 1) / 2
        local along = g.at + 0.5 - g.dir * 3
        s.race = nil
        if g.axis == "x" then
            line_up(p, s, ti, along, g.y or GROUND, mid, g.dir, 0)
        else
            line_up(p, s, ti, mid, g.y or GROUND, along, 0, g.dir)
        end
        tell(p, "racelap 0 0")
        core.log(`track_game: {s.name} laps {track_name(ti)} on their own`)
    end

    local function remove_bot(b: Bot)
        local m = b.engine
        if m then MOTOR.stop(m) end
        if b.driver then core.ecs.kill(b.driver) end
        core.ecs.kill(b.id)
    end

    -- A bot into the other room: its state in the store for relay_step
    -- there ("in ..."), its kart gone from here until it comes back.
    local function bot_send(b: Bot, ti: number, how: string, pose: any)
        core.shared_storage_set(bot_key(ti, b.n), `{how} {bot_state(b, pose)}`)
        remove_bot(b)
        b.away, b.engine, b.driver = true, nil, nil
        core.log(`track_game: {b.name} drove into the {if how == "in" then "Inferno" else "track"}`)
    end


    -- The podium beside each track's start line: three steps, the winner's
    -- the highest in the middle, the second's on one side and the third's on
    -- the other, with room in front of them, between them and the road, for
    -- three karts parked. Built once a track's start line is in memory
    -- (Pod.step): on the first side of the road and as near the line as a
    -- free patch is -- ground that is not road or paddock, nothing on it 5
    -- high, so it stands on no way anybody drives -- and kept in the store,
    -- `stored(ti, "podium")`, as "x y z ax az ox oz" or "none".
    -- Its cells, `a` 0..5 along the road and `o` 0..4 away from it: the
    -- karts on o 0..2, the steps on 3..4; step k on a 2k-2..2k-1.
    type Podium = { x: number, y: number, z: number, ax: number, az: number, ox: number, oz: number }
    -- One table: this chunk is at Luau's 200 locals.

    local Pod = {
        at = {} :: { [number]: Podium | false },
        checked = 0,
        TROPHY = core.model_id("track_core:winner_cup"),
        BASE = core.node_id("track_core:podium"),
        -- the steps from a to the other end: second, first, third
        TOP = { core.node_id("track_core:podium_silver"), core.node_id("track_core:podium_gold"),
                core.node_id("track_core:podium_bronze") },
        HIGH = { 2, 3, 1 },
        STEP_OF_PLACE = { 2, 1, 3 },
        ROAD = core.node_id("track_core:road"),
        PADDOCK = core.node_id("track_core:paddock"),
    }
    core.ecs.component("track_game:podium", { "track_podium" })

    function Pod.cell(q: Podium, a: number, o: number): (number, number)
        return q.x + a * q.ax + o * q.ox, q.z + a * q.az + o * q.oz
    end
    -- The middle of the cells a..a+1 by o..o+n-1.
    function Pod.mid(q: Podium, a: number, o: number, n: number): (number, number)
        local x0, z0 = Pod.cell(q, a, o)
        local x1, z1 = Pod.cell(q, a + 1, o + n - 1)
        return (x0 + x1) / 2 + 0.5, (z0 + z1) / 2 + 0.5
    end

    -- Where the camera looks at the podium from (Pod.show's "podium", the
    -- client's core.fixed_view): 12 back towards the road and 38 degrees up
    -- from the middle of the steps, 2.5 over the ground.
    function Pod.eye(q: Podium): (number, number, number, number, number, number)
        local cx, cz = Pod.mid(q, 2, 1, 4)
        local ty = q.y + 2.5
        local back, up = 12 * math.cos(math.rad(38)), 12 * math.sin(math.rad(38))
        return cx - q.ox * back, ty + up, cz - q.oz * back, cx, ty, cz
    end

    -- Whether that camera sees the three on their steps: "wait" for a cell
    -- not in memory, "no" for anything solid in the way, within a node of the
    -- camera or over the steps up to 64 (under a loop or a bridge they stood
    -- in the dark: the loops track), "ok". A podium behind a hillside was reported
    -- from play (2026-12-01): its footprint was free, the view of it was not.
    -- Cutting the sight line through left the camera in a slot of stone.
    -- `bay`: the podium `bay` from the road, and the ground's own (core:)
    -- between it and the road, over it and either side of it may go
    -- (Pod.build) -- a start line in a cutting, as the Inferno track's is.
    function Pod.sight(q: Podium, bay: number?): string
        local function blocks(x: number, y: number, z: number): boolean
            local id = core.get_block(x, y, z)
            if id == 0 or not core.node_solid(id) then return false end
            if bay == nil or string.sub(core.node_name(id), 1, 5) ~= "core:" then return true end
            local a = (x - q.x) * q.ax + (z - q.z) * q.az
            local o = (x - q.x) * q.ox + (z - q.z) * q.oz
            return not (a >= -1 and a <= 6 and o > -bay and o <= 4 and y >= q.y and y <= q.y + 24)
        end
        local ex, ey, ez = Pod.eye(q)
        for dx = -1, 1 do
            for dy = -1, 1 do
                for dz = -1, 1 do
                    local x, y, z = math.floor(ex) + dx, math.floor(ey) + dy, math.floor(ez) + dz
                    if not core.loaded(x, y, z) then return "wait" end
                    if blocks(x, y, z) then return "no" end
                end
            end
        end
        for a = 0, 5 do
            for o = 0, 4 do
                local x, z = Pod.cell(q, a, o)
                for y = q.y + 3, q.y + 64 do
                    -- high up, a chunk never sent is sky
                    if not core.loaded(x, y, z) then
                        if y <= q.y + 16 then return "wait" end
                        break
                    end
                    if blocks(x, y, z) then return "no" end
                end
            end
        end
        local seen: { [string]: boolean } = {}
        for k = 1, 3 do
            local tx, tz = Pod.mid(q, 2 * k - 2, 3, 2)
            local ty = q.y + Pod.HIGH[k] + 1.2
            local n = math.ceil(math.sqrt((tx - ex) ^ 2 + (ty - ey) ^ 2 + (tz - ez) ^ 2) / 0.2)
            for i = 0, n do
                local f = i / n
                local x = math.floor(ex + (tx - ex) * f)
                local y = math.floor(ey + (ty - ey) * f)
                local z = math.floor(ez + (tz - ez) * f)
                local a = (x - q.x) * q.ax + (z - q.z) * q.az
                local o = (x - q.x) * q.ox + (z - q.z) * q.oz
                local key = `{x} {y} {z}`
                if (a >= 0 and a <= 5 and o >= 0 and o <= 4) or seen[key] then continue end
                seen[key] = true
                if not core.loaded(x, y, z) then return "wait" end
                if blocks(x, y, z) then return "no" end
            end
        end
        return "ok"
    end

    -- A podium kept from before the sight was looked at, in the way of no
    -- one's view now: its steps taken away, for another place.
    function Pod.remove(q: Podium)
        for a = 0, 5 do
            for o = 3, 4 do
                local x, z = Pod.cell(q, a, o)
                for h = 0, 2 do
                    local id = core.get_block(x, q.y + h, z)
                    if id == Pod.BASE or table.find(Pod.TOP, id or 0) ~= nil then core.set_block(x, q.y + h, z, 0) end
                end
            end
        end
    end

    -- "ok", "no", or "wait" for a footprint not all in memory. `bay`: the
    -- ground's own stone and earth may go (a hillside, Pod.sight), no other
    -- block.
    function Pod.fits(q: Podium, bay: number?): string
        for a = 0, 5 do
            for o = 0, 4 do
                local x, z = Pod.cell(q, a, o)
                if not core.loaded(x, q.y, z) then return "wait" end
                local under = core.get_block(x, q.y - 1, z)
                if under == 0 or under == Pod.ROAD or under == Pod.PADDOCK then return "no" end
                for y = q.y, q.y + 4 do
                    -- its own steps are no obstacle: a podium built and not
                    -- kept in the store (a server stopped before it saved
                    -- it) found its own place taken, and none (2026-12-06)
                    local id = core.get_block(x, y, z)
                    if id ~= 0 and id ~= Pod.BASE and table.find(Pod.TOP, id or 0) == nil

                        and not (bay ~= nil and string.sub(core.node_name(id), 1, 5) == "core:") then return "no" end
                end
            end
        end
        -- and seen from the road, from where the camera will be
        return Pod.sight(q, bay)
    end

    -- Where, whether that is sure yet, and how far from the road a bay is
    -- to be cut for it (none when there is nothing to cut).
    function Pod.find(ti: number): (Podium?, boolean, number?)
        local g = TRACKS[ti].gates[1]
        local y = g.y or GROUND
        for _, dig in { false, true } do
            for d = 2, 8 do
                for _, shift in { 2, -8, 8, -14 } do
                    for _, side in { 1, -1 } do
                        local edge = if side == 1 then g.to else g.from
                        local along, out = g.at + shift * g.dir, edge + side * d
                        local q: Podium = if g.axis == "x"
                            then { x = along, y = y, z = out, ax = g.dir, az = 0, ox = 0, oz = side }
                            else { x = out, y = y, z = along, ax = 0, az = g.dir, ox = side, oz = 0 }
                        local bay = if dig then d else nil
                        local fit = Pod.fits(q, bay)
                        if fit == "wait" then return nil, false, nil end
                        if fit == "ok" then return q, true, bay end
                    end
                end
            end
        end
        return nil, true, nil
    end

    function Pod.build(q: Podium, bay: number?)
        -- a hillside cut back first: the footprint, and with a bay the ground
        -- between it and the road and either side, open to the sky
        local b = bay or 0
        for a = if bay then -1 else 0, if bay then 6 else 5 do
            for o = 1 - b, 4 do
                local x, z = Pod.cell(q, a, o)
                for y = q.y, q.y + (if bay then 24 else 8) do
                    if string.sub(core.node_name(core.get_block(x, y, z)), 1, 5) == "core:" then
                        core.set_block(x, y, z, 0)
                    end
                end
            end
        end
        for a = 0, 5 do
            local k = a // 2 + 1
            for o = 3, 4 do
                local x, z = Pod.cell(q, a, o)
                for h = 1, Pod.HIGH[k] do
                    core.set_block(x, q.y + h - 1, z, if h == Pod.HIGH[k] then Pod.TOP[k] else Pod.BASE)
                end
            end
        end
    end

    function Pod.step()
        if clock - Pod.checked < 2 then return end
        Pod.checked = clock
        for ti, tr in TRACKS do
            -- A start line taken away leaves its track with no gates: nothing
            -- to put a podium by, and here(nil) threw every 2 s from then on.
            local g = tr.gates[1]
            if Pod.at[ti] ~= nil or g == nil or not here(g) then continue end
            -- "none" looked for again once a server start: the Inferno
            -- track's was kept from before a bay could be cut (Pod.build), and
            -- it never had a podium (2026-12-06).
            local kept = core.storage_get(stored(ti, "podium"))
            local w = string.split(kept, " ")
            if #w == 7 then
                local kq: Podium = { x = tonumber(w[1]) :: number, y = tonumber(w[2]) :: number, z = tonumber(w[3]) :: number,
                                     ax = tonumber(w[4]) :: number, az = tonumber(w[5]) :: number,
                                     ox = tonumber(w[6]) :: number, oz = tonumber(w[7]) :: number }
                -- built before the view of it was looked at: out of sight,
                -- it moves
                local view = Pod.sight(kq)
                if view == "wait" then continue end
                if view == "ok" then
                    -- its steps put back if they are gone: the store is
                    -- written at once, the blocks with their chunk, and a
                    -- server stopped in between kept the one and not the
                    -- other (the ring's figures stood on air, 2026-12-01)
                    local gx, gz = Pod.cell(kq, 2, 3)
                    if not core.loaded(gx, kq.y + 2, gz) then continue end
                    if core.get_block(gx, kq.y + 2, gz) ~= Pod.TOP[2] then
                        Pod.build(kq)
                        core.log(`track_game: {track_name(ti)}'s podium built again, its steps were gone`)
                    end
                    Pod.at[ti] = kq
                    continue
                end
                Pod.remove(kq)
                core.storage_set(stored(ti, "podium"), "")
                core.log(`track_game: {track_name(ti)}'s podium at {kq.x} {kq.y} {kq.z} out of sight from the road: moved`)
            end
            local q, sure, bay = Pod.find(ti)
            if not sure then continue end
            if q == nil then
                if kept ~= "none" then
                    core.storage_set(stored(ti, "podium"), "none")
                    core.log(`track_game: no room for a podium by {track_name(ti)}'s start line`)
                end
                Pod.at[ti] = false
                continue
            end
            Pod.build(q, bay)
            Pod.at[ti] = q
            core.storage_set(stored(ti, "podium"), `{q.x} {q.y} {q.z} {q.ax} {q.az} {q.ox} {q.oz}`)
            core.log(`track_game: a podium by {track_name(ti)}'s start line at {q.x} {q.y} {q.z}`)
        end
    end

    -- The race over: the first three on the podium, each on their step
    -- facing the road with their own kart parked in front, the winner holding
    -- up the gold cup and the others waving; and everybody in the race
    -- looking at it from the road ("podium x y z yaw").
    function Pod.show(r: Race, names: { string })
        local q = Pod.at[r.ti]
        if not q then return end
        local ids = {}
        local yaw = math.atan2(-q.ox, q.oz)   -- facing the road
        for place = 1, math.min(3, #names) do
            local name = names[place]
            local k = Pod.STEP_OF_PLACE[place]
            local tint, parts = 0, { 0, 0, 0, 0, 0 }
            local bot = nil
            for _, b in r.bots do
                if b.name == name then bot = b end
            end
            if bot ~= nil then tint = bot.paint else tint, parts = kart_look(kart_of(name)) end
            local x, z = Pod.mid(q, 2 * k - 2, 3, 2)
            local fig = core.ecs.spawn("track_game:podium", x, q.y + Pod.HIGH[k], z)
            if fig ~= nil then
                core.ecs.visible(fig, true)
                core.ecs.model(fig, ROBOT_MODEL)
                core.ecs.set(fig, "yaw", yaw)
                -- a player as they are: their species and colours
                for p, pl in players do
                    if pl.name == name then core.ecs.livery(fig, p) end
                end
                if place == 1 then
                    core.ecs.wear(fig, 7, Pod.TROPHY, 0)
                    core.ecs.clip(fig, "trophy")
                else
                    core.ecs.clip(fig, "podium_wave")
                end
                table.insert(ids, fig)
            end
            local kx, kz = Pod.mid(q, 2 * k - 2, 0, 3)
            local kart = core.ecs.spawn("track_game:podium", kx, q.y, kz)
            if kart ~= nil then
                core.ecs.visible(kart, true)
                core.ecs.model(kart, KART_MODEL)
                core.ecs.set(kart, "yaw", yaw)
                for i, m in parts do
                    if m ~= 0 then core.ecs.wear(kart, i, m, tint) end
                end
                if tint ~= 0 then core.ecs.wear(kart, 6, KART_MODEL, tint) end
                table.insert(ids, kart)
            end
        end
        r.podium = ids
        for m in r.members do Pod.view(r, m) end
    end

    -- A member's camera on the podium for Pod.FOR seconds, their kart held
    -- meanwhile: driving on blind under it, a racer who had just finished
    -- the Inferno track was in the Inferno before it was over. Who was in
    -- the other room when the race ended gets it on coming back (race_back).
    Pod.FOR = 10
    function Pod.view(r: Race, p: number): ()
        local q = Pod.at[r.ti]
        local s = players[p]
        if not q or s == nil then return end
        local cx, cz = Pod.mid(q, 2, 1, 4)
        local look = math.deg(math.atan2(q.ox, -q.oz))   -- from the road towards it
        tell(p, string.format("podium %.2f %.2f %.2f %.1f", cx, q.y + 2.5, cz, look))
        if s.driving then
            hold(p)
            s.held, s.quiet = Pod.FOR, true
        end
        r.view_until = math.max(r.view_until or 0, clock + Pod.FOR)
    end

    -- A member out of a race (out of the kart, off the track, into another
    -- lobby): with the podium up, their camera back to their eye too.
    function Pod.leave(r: Race, p: number)
        if r.members[p] == nil then return end
        r.members[p] = nil
        if r.podium ~= nil then tell(p, "podium off") end
    end

    local function end_race(r: Race)
        for _, b in r.bots do
            if b.done == nil and r.state == "run" then
                core.log(string.format("track_game: %s did not finish on %s: lap %d, at %.1f %.1f, going to point %d",
                                       b.name, track_name(r.ti), b.laps, b.x, b.z, b.point))
            end
            if b.away then
                core.shared_storage_set(bot_key(r.ti, b.n), "end")   -- the other room's to take off
            else
                remove_bot(b)
            end
        end
        for q in r.members do
            local s = players[q]
            if s ~= nil and s.race == r.ti then
                s.race, s.armed, s.lapping = nil, false, false
            end
            if s ~= nil then s.fin = nil end
            tell(q, "racelap 0 0")
            tell(q, "pos 0 0")
            if r.podium ~= nil then tell(q, "podium off") end
        end
        for _, id in r.podium or {} do core.ecs.kill(id) end
        races[r.ti] = nil
        core.log(`track_game: the race on {track_name(r.ti)} is over`)
        if TRACKS[r.ti].key == "inferno" then
            core.shared_storage_set(Sync.key("out", r.ti), "")
            core.shared_storage_set(Sync.key("res", r.ti), "")
            Sync.places[r.ti] = nil
        end
    end

    -- A member driven into the other room (the Inferno track): out of the
    -- members for now, in `away` by name until back (race_back) or 3 minutes.
    -- One who had finished it: in `gone`, the podium kept for them.
    local function race_away(s: Racer): ()
        local r = races[(s.race or s.fin) :: number]
        if r == nil or r.mode == "relay" then return end
        if s.race ~= nil and r.ended == nil then
            r.away[s.name] = clock
        else
            local gone = r.gone or {}
            gone[s.name] = clock
            r.gone = gone
        end
    end

    -- A driver back in this room still in race `ti`, or through with it (its
    -- kart's carry says so): racing on, or the podium if it is up.
    local function race_back(p: number, s: Racer, ti: number): ()
        local r = races[ti]
        if r == nil or r.mode == "relay" then
            if not INFERNO then core.log(`track_game: {s.name} back, {track_name(ti)}'s race is over`) end
            return
        end
        local gone = r.gone or {}
        if r.away[s.name] == nil and gone[s.name] == nil then return end
        core.log(`track_game: {s.name} back in {track_name(ti)}'s race{if r.podium then ", to the podium" else ""}`)
        r.away[s.name], gone[s.name] = nil, nil
        r.members[p] = { ready = true }
        if r.board ~= nil then tell(p, "results " .. (r.board :: string)) end
        if r.podium ~= nil then Pod.view(r, p) end
    end

    -- A bot's kart and its driver: a player's kart nobody is in (core.craft
    -- "kart"), painted as a garage paints one (three dyes), the robot sat in
    -- it, and its engine going round. At x y z facing yaw, going `speed`.
    local function make_bot(n: number, path: { { number } }, x: number, y: number, z: number, yaw: number,
                            top: number, paint: number, speed: number): Bot?
        -- Looked up again if it was not there when this file loaded: in the
        -- Inferno's room the kart is inferno_track's, and the bots there
        -- drove sitting on nothing (2026-12-06).
        if KART_MODEL == 0 then
            KART_MODEL = core.model_id("track_core:kart")
            core.log(`track_game: the kart's model found late ({KART_MODEL})`)
        end
        local id = core.ecs.spawn(BOT, x, y, z)
        if id == nil then return nil end
        core.ecs.visible(id, true)
        core.ecs.model(id, KART_MODEL)
        core.ecs.set(id, "yaw", yaw)
        core.craft.make(id, "kart", 150, KART.width / 2, 0.5, KART.length / 2, KART.accel, top, KART.turn)
        if speed > 0 then core.craft.place(id, x, y, z, yaw, speed) end
        core.ecs.wear(id, 6, KART_MODEL, paint)
        local driver = core.ecs.spawn(BOT, x, y, z)
        if driver ~= nil then
            core.ecs.visible(driver, true)
            core.ecs.model(driver, ROBOT_MODEL)
            core.craft.mount(driver, id, 0, 0, 0)
            core.ecs.clip(driver, "drive_idle")
        end
        return { id = id, driver = driver, n = n, name = BOT_NAMES[n] or `Bot {n}`,
                 path = path, point = 1, next = 1, laps = 0, lapping = false,
                 x = x, z = z, was_x = x, was_z = z, checked = clock, stuck = false,
                 backing = 0, flat_y = y, top_seen = false, off = 0,
                 since_point = clock, put_at = -100, back = 0, speed = speed,
                 uses = 0, use_at = 0, spin = 0, star = 0, place = 1, top = top, paint = paint,
                 engine = MOTOR.start(x, y, z, MOTOR.GAIN) }
    end

    -- Everybody on the grid, in a random order, and the count.
    local function start_race(r: Race)
        local who: { any } = {}
        for q in r.members do table.insert(who, q) end
        if r.mode == "bots" then
            local path = line_of(r.ti)
            for n = 1, RACE_BOTS do
                table.insert(who, { bot = n, path = path })
            end
        end
        for i = #who, 2, -1 do
            local j = math.random(1, i)
            who[i], who[j] = who[j], who[i]
        end
        for k, w in who do
            local x, y, z, lx, lz = grid_slot(r.ti, k)
            if type(w) == "number" then
                local s = players[w]
                if s ~= nil then
                    line_up(w, s, r.ti, x, y, z, lx, lz)
                    s.race = r.ti
                    tell(w, `racelap 0 {RACE_LAPS}`)
                end
            else
                local top = KART.sprint * (0.92 + 0.02 * w.bot)   -- a little slower or faster each
                local paint = (kart_look({ paint = { math.random(1, #DYES), math.random(1, #DYES), math.random(1, #DYES) },
                                           part = { 0, 0, 0, 0, 0 } }))
                local b = make_bot(w.bot, w.path, x, y, z, math.atan2(lx, -lz), top, paint, 0)
                if b ~= nil then
                    b.inferno = TRACKS[r.ti].key == "inferno"
                    local g1 = TRACKS[r.ti].gates[1]
                    b.wide = g1.to - g1.from + 1 >= 14
                    table.insert(r.bots, b)
                    core.shared_storage_set(bot_key(r.ti, w.bot), "")   -- nothing left from a race before
                end
            end
        end
        r.state, r.go, r.order = "count", clock + COUNTDOWN, {}
        core.log(`track_game: a race on {track_name(r.ti)}, {#who} on the grid ({r.mode})`)
    end

    -- ------------------------------------------------ a bot at the wheel
    -- tools' scripted driver (src/client/main.cpp: drive_towards, loop_wheel,
    -- walk_resume), here for a kart nobody is in: towards the next point of
    -- the track's line, slowing for the bend after it, straight up and round
    -- a loop following the lane it goes over, backing off a wall it is stuck at.
    local GRIP_FROM, GRIP_TOP = 0.5, 0.5   -- src/core/physics/player.cpp kGripLossFrom, kGripAtTop
    local function turn_rate(speed: number): number
        local v = math.abs(speed)
        local grip = math.min(1, v / 4)
        local from = KART.sprint * GRIP_FROM
        if v > from then grip *= 1 - (1 - GRIP_TOP) * math.min(1, (v - from) / (KART.sprint - from)) end
        return KART.turn * grip
    end
    local function wrap(a: number): number
        while a > math.pi do a -= 2 * math.pi end
        while a < -math.pi do a += 2 * math.pi end
        return a
    end
    -- The chassis's front and right from a pose (core/physics/craft.h craft_point).
    local function axes(yaw: number, pitch: number, roll: number): ({ number }, { number })
        local sy, cy, sp, cp = math.sin(yaw), math.cos(yaw), math.sin(pitch), math.cos(pitch)
        local sr, cr = math.sin(roll), math.cos(roll)
        local front = { sy * cp, sp, -cy * cp }
        local right = { cy * cr + sy * sp * sr, -cp * sr, sy * cr - cy * sp * sr }
        return front, right
    end

    -- `others`: every other kart in the race, { x, z, speed }, to keep off.
    local function bot_keys(b: Bot, pose: any, dt: number, others: { { number } }): (number, number, number)
        local path = b.path
        local n = #path
        local x: number, y: number, z: number = pose.x, pose.y, pose.z
        -- Carried somewhere (a portal): on from the nearest leg ahead.
        if (x - b.x) ^ 2 + (z - b.z) ^ 2 > 36 then
            local fx, fz = math.sin(pose.yaw), -math.cos(pose.yaw)
            local best, best_d = b.point, 1e30
            for k = 0, n - 1 do
                local i = (b.point - 1 + k) % n + 1
                local a = path[(i - 2) % n + 1]
                local ab = { path[i][1] - a[1], path[i][2] - a[2] }
                local l2 = ab[1] * ab[1] + ab[2] * ab[2]
                if l2 > 1e-3 and ab[1] * fx + ab[2] * fz > 0 then
                    local t = math.clamp(((x - a[1]) * ab[1] + (z - a[2]) * ab[2]) / l2, 0, 1)
                    local d = math.sqrt((x - a[1] - ab[1] * t) ^ 2 + (z - a[2] - ab[2] * t) ^ 2)
                    if d < best_d - 0.5 then best, best_d = i, d end
                end
            end
            b.point = best
        end
        b.x, b.z = x, z

        local to = path[b.point]
        local prev = path[(b.point - 2) % n + 1]
        local gx, gz = to[1] - x, to[2] - z
        local dist = math.sqrt(gx * gx + gz * gz)
        local fast = pose.speed > 8
        local lx, lz = to[1] - prev[1], to[2] - prev[2]
        -- Gone past it along the leg, near it: at any speed, or a bot put
        -- back beside a point turned round for it.
        local past = dist < 8 and (-gx * lx - gz * lz) > 0
        if dist < (if fast then 3 else 1.5) or past then
            b.point = b.point % n + 1
            b.since_point = clock
            to = path[b.point]
            prev = path[(b.point - 2) % n + 1]
            gx, gz = to[1] - x, to[2] - z
            dist = math.sqrt(gx * gx + gz * gz)
        end

        local front, right = axes(pose.yaw, pose.pitch, pose.roll)
        -- Tipped more than a banked turn's 27 degrees (cos 0.89): up a loop,
        -- on a wall. The road's height kept from where it was level: taken
        -- on the way up a wall, it was the wall's top edge the bot steered to.
        local looping = math.abs(pose.pitch) > 0.3 or math.cos(pose.pitch) * math.cos(pose.roll) < 0.8
        if math.abs(pose.pitch) < 0.15 and math.abs(pose.roll) < 0.15 then b.flat_y = y end
        local to_loop = to[3] == 1
        local lp = if to_loop then b.point elseif prev[3] == 1 then (b.point - 2) % n + 1 else nil
        if to_loop and not looping then b.top_seen = false end

        local fwd: number, wheel: number, boost: number = 0, 0, 0
        if looping and lp ~= nil then
            -- Round a loop: where the road has got to across, by how far
            -- round the nose is, a little ahead of it.
            local a0, top, out = path[(lp - 2) % n + 1], path[lp], path[lp % n + 1]
            local fx, fz = top[1] - a0[1], top[2] - a0[2]
            local fl = math.max(math.sqrt(fx * fx + fz * fz), 1e-3)
            fx, fz = fx / fl, fz / fl
            local ix, iz = out[1] - a0[1], out[2] - a0[2]
            local sx, sz = ix - fx * (ix * fx + iz * fz), iz - fz * (ix * fx + iz * fz)
            local wide = math.sqrt(sx * sx + sz * sz)
            if wide > 1e-3 then
                sx, sz = sx / wide, sz / wide
                local ang = math.atan2(front[2], front[1] * fx + front[3] * fz)
                if ang < 0 then ang += 2 * math.pi end
                if ang > 0.75 * math.pi and ang < 1.25 * math.pi then b.top_seen = true end
                if not b.top_seen and ang > 1.5 * math.pi then ang = 0 end
                if b.top_seen and ang < 0.5 * math.pi then ang = 2 * math.pi end
                local ahead = math.min(ang + 0.8, 2 * math.pi)
                local sl = math.acos(math.clamp(1 - ahead / math.pi, -1, 1)) / math.pi
                local u = math.clamp((sl - 0.2) / 0.6, 0, 1)
                local want = wide * (0.5 - 0.5 * math.cos(u * math.pi))
                local now = (x - a0[1]) * sx + (z - a0[2]) * sz
                local drift = pose.vx * sx + pose.vz * sz
                local push = 0.4 * (want - now) - 0.1 * drift
                wheel = math.clamp(push * (sx * right[1] + sz * right[3]), -1, 1)
            end
            fwd = 1
        elseif looping then
            -- A wall ride or a kicker: along the leg, at the height the road had.
            local ax, az = to[1] - prev[1], to[2] - prev[2]
            local l2 = math.max(ax * ax + az * az, 1e-3)
            local t = math.clamp(((x - prev[1]) * ax + (z - prev[2]) * az) / l2, 0, 1)
            local ox, oy, oz = prev[1] + ax * t - x, b.flat_y - y, prev[2] + az * t - z
            local push = 0.4 * (ox * right[1] + oy * right[2] + oz * right[3])
                - 0.1 * (pose.vx * right[1] + pose.vy * right[2] + pose.vz * right[3])
            wheel = math.clamp(push, -1, 1)
            -- Just over the 16 m/s a wall holds a kart at (vehicle.cpp
            -- kWallFast): at 20-23 a bot slid down the ring's wall as it
            -- rolled back flat and tipped over at its foot; the scripted
            -- driver went round it at 15-16.
            -- Tipped sideways only: nose up a kicker, flat out for the jump.
            fwd = if math.abs(pose.roll) < 0.6 or pose.speed < 17 then 1 elseif pose.speed > 18.5 then -1 else 0
        else
            -- Its own lane, a little to one side of the line on the road
            -- (b.n: three lanes 1.8 m apart, more than a kart's 1.7), so five
            -- bots are not one queue on it and two side by side do not touch
            -- (0.6 apart they bumped all the time); two in a lane follow.
            -- None at a loop's way in, which wants the middle, nor on a road
            -- one lane wide (the loop, the ring, the Inferno's: 7-8 across):
            -- 1.8 to the side there put them by the ring's banks and walls.
            local lane = if to_loop or prev[3] == 1 or not b.wide then 0 else ((b.n - 1) % 3 - 1) * 1.8
            local ll = math.max(math.sqrt(lx * lx + lz * lz), 1e-3)
            gx += -lz / ll * lane
            gz += lx / ll * lane
            local err = wrap(math.atan2(gx, -gz) - pose.yaw)
            local reversing = pose.speed < -0.5
            local stopped = math.abs(pose.speed) < 1
            if math.abs(err) > 2.2 or (reversing and math.abs(err) > 1) or (stopped and math.abs(err) > 1.2) then
                fwd, wheel = -1, -math.clamp(err * 2.5, -1, 1)
            else
                wheel = math.clamp(err * 2.5, -1, 1)
                local rate = turn_rate(math.max(math.abs(pose.speed), 4))
                local bend = if math.abs(err) > 0.2 then rate * 4 / math.abs(err) else KART.sprint
                local turn = 0
                if not to_loop then
                    local nx = path[b.point % n + 1]
                    turn = math.abs(wrap(math.atan2(nx[1] - to[1], -(nx[2] - to[2])) - math.atan2(lx, -lz)))
                end
                local at = if turn > 0.2 then math.max(rate * 3 / turn, 4) else KART.sprint
                local want = math.min(KART.sprint, bend, math.sqrt(at * at + 24 * dist))
                -- A kart just ahead in its way: no faster than it, and a
                -- little to the side of it.
                local fx, fz = math.sin(pose.yaw), -math.cos(pose.yaw)
                for _, o in others do
                    local ox, oz = o[1] - x, o[2] - z
                    local ahead, side = ox * fx + oz * fz, ox * fz * -1 + oz * fx
                    -- Further back into a loop: two in one at once knock each
                    -- other off it.
                    -- Not one all but stopped: the bots behind queued up after
                    -- one that stalled, a train stood at a loop's foot.
                    if ahead > 0 and ahead < (if to_loop then 14 else 7) and math.abs(side) < 1.8 and o[3] > 3 then
                        want = math.min(want, math.max(o[3] - 0.5, 4))
                        wheel = math.clamp(wheel + (if side > 0 then -0.25 else 0.25), -1, 1)
                    end
                end
                fwd = if pose.speed < want then 1 elseif pose.speed > want + 1.5 then -1 else 0
                if to_loop or (math.abs(err) < 0.1 and dist > 30) then boost = 1 end
            end
        end

        -- Not moved for half a second with the throttle down: back off.
        if clock - b.checked > 0.5 then
            b.stuck = (x - b.was_x) ^ 2 + (z - b.was_z) ^ 2 < 0.0625
            b.was_x, b.was_z, b.checked = x, z, clock
        end
        if b.stuck and not looping and clock >= b.backing then
            b.backing, b.stuck = clock + 1, false
        end
        if clock < b.backing then
            local err = wrap(math.atan2(gx, -gz) - pose.yaw)
            fwd, wheel, boost = -1, -math.clamp(err * 2.5, -1, 1), 0
        end
        return fwd, wheel, boost
    end

    local function ordinal(k: number): string
        return if k == 1 then "1st" elseif k == 2 then "2nd" elseif k == 3 then "3rd" else `{k}th`
    end

    local function finish(r: Race, name: string, p: number?)
        local t = clock - r.go
        local ps = if p ~= nil then players[p] else nil
        if ps ~= nil then ps.fin = r.ti end
        table.insert(r.order, { name = name, t = t })
        local k = #r.order
        if k == 1 then
            for q in r.members do
                local qs = players[q]
                if q ~= p and qs ~= nil and qs.race == r.ti then
                    core.notice(q, `{RACE_AFTER_FIRST} s left to finish`)
                end
            end
        end
        core.log(string.format("track_game: %s finished %s on %s, %.3f s", name, ordinal(k), track_name(r.ti), t))
        for q in r.members do
            if q == p then
                core.notice(q, string.format("You finished %s: %.2f s", ordinal(k), t))
                -- On their screen: the clock stopped, the place and the time big.
                tell(q, string.format("finish %d %.3f", k, t))
            else
                core.chat(q, string.format("%s finished %s: %.2f s", name, ordinal(k), t))
            end
        end
    end

    -- Off the road for OFF_ROAD as a player is (put back on the nearest), or
    -- at one point of its line for 12 s (put back on the line before it):
    -- facing the way the line goes. True when it was put back.
    local function bot_recover(b: Bot, pose: any, dt: number): boolean
        if over_road(pose.x, pose.y, pose.z) then b.off = 0 else b.off += dt end
        if b.off < OFF_ROAD and clock - b.since_point <= 12 then return false end
        -- Put back again within 4 s: where it was put does not hold it (a
        -- bank's cell). Then on the line, a point further back each time.
        b.back = if clock - b.put_at < 4 then b.back + 1 else 0
        b.put_at = clock
        local np = #b.path
        if b.back > 0 then b.point = (b.point - 2) % np + 1 end
        local to = b.path[b.point]
        local fromp = b.path[(b.point - 2) % np + 1]
        local on_line = b.back > 0 or b.off < OFF_ROAD
        local ax, az = if on_line then fromp[1] else pose.x, if on_line then fromp[2] else pose.z
        local rx, rz, ry = road_near(ax, pose.y, az)
        if rx ~= nil and rz ~= nil then
            core.craft.place(b.id, rx, ry or GROUND, rz, math.atan2(to[1] - fromp[1], -(to[2] - fromp[2])), 0)
            core.log(string.format("track_game: %s put back at %.1f %.1f (%s)", b.name, rx, rz,
                                   if b.off >= OFF_ROAD then "off the road" else "stuck"))
            b.x, b.z = rx, rz
        else
            core.log(string.format("track_game: %s off the road at %.1f %.1f %.1f, no road near (%s)", b.name, pose.x,
                                   pose.y, pose.z, if b.off >= OFF_ROAD then "off the road" else "stuck"))
        end
        b.off, b.since_point = 0, clock
        core.craft.keys(b.id, 0, 0, 0, 0)
        return true
    end

    -- A bot hit (a shell, a banana, the lightning): round on the spot for
    -- SPIN, most of its speed gone, as a player's kart is (hit).
    local function bot_spin(b: Bot, why: string)
        if b.star > 0 or (b.bullet or 0) > 0 or b.spin > 0 or b.done then return end
        b.spin = SPIN
        local pose = core.craft.pose(b.id)
        if pose ~= nil then
            core.craft.push(b.id, -pose.vx * 0.8, 0, -pose.vz * 0.8)
            core.play_sound(SND .. "spin", pose.x, pose.y + 1, pose.z)
        end
        core.log(`track_game: {b.name} hit by {why}`)
    end

    -- Struck by the lightning: spun, and slow for SLOW with static on it.
    local function bot_zap(b: Bot, why: string)
        if b.star > 0 or b.done then return end
        b.slow = SLOW
        zapped[`b{b.id}`] = clock
        bot_spin(b, why)
    end

    bot_bolt = function(ti: number?, why: string)
        local r = if ti ~= nil then races[ti] else nil
        if r == nil then return end
        for _, b in r.bots do
            if not b.away then bot_zap(b, why) end   -- one in the other room: Sync's there
        end
    end

    bot_hit = function(x: number, y: number, z: number, track: number?, owner: number, age: number): boolean
        local r = if track ~= nil then races[track] else nil
        if r == nil then return false end
        for _, b in r.bots do
            if (b.x - x) ^ 2 + (b.z - z) ^ 2 < HIT * HIT and not (owner == -b.id and age < 0.6) and b.done == nil then
                local pose = core.craft.pose(b.id)
                if pose ~= nil and math.abs(pose.y - y) < 2 then
                    bot_spin(b, "a shell or a banana")
                    return true
                end
            end
        end
        return false
    end

    bot_karts = function(): { Kart }
        local out: { Kart } = {}
        for _, r in races do
            if r.state ~= "run" and r.state ~= "count" then continue end
            for _, b in r.bots do
                if b.away then continue end
                local pose = core.craft.pose(b.id)
                if pose ~= nil then
                    local sy, cy, sp, cp = math.sin(pose.yaw), math.cos(pose.yaw), math.sin(pose.pitch), math.cos(pose.pitch)
                    table.insert(out, { key = `b{b.id}`, name = b.name, bot = b, x = pose.x, y = pose.y, z = pose.z,
                                        vx = pose.vx, vy = pose.vy, vz = pose.vz, fx = sy * cp, fy = sp, fz = -cy * cp,
                                        tilted = math.abs(pose.pitch) > 0.3 or math.abs(pose.roll) > 0.35 })
                end
            end
        end
        return out
    end

    -- The leader a blue shell flies for on track ti: in a race, whoever is
    -- first (a player or a bot); else the first of the players lapping it.
    -- Not its thrower: one in the lead throws it at the second.
    leader_of = function(ti: number?, thrower: string): (number?, any?)
        if ti == nil then return nil, nil end
        local r = races[ti]
        local function pick(place: number): (number?, any?)
            if r ~= nil and r.state == "run" then
                for q in r.members do
                    local qs = players[q]
                    if qs ~= nil and qs.race == ti and qs.place == place and qs.name ~= thrower then return q, nil end
                end
                for _, b in r.bots do
                    if not b.away and b.done == nil and b.place == place and b.name ~= thrower then return nil, b end
                end
            else
                for q, qs in players do
                    if qs.driving and qs.track == ti and qs.lapping and qs.place == place and qs.name ~= thrower then
                        return q, nil
                    end
                end
            end
            return nil, nil
        end
        local p1, b1 = pick(1)
        if p1 == nil and b1 == nil then return pick(2) end
        return p1, b1
    end

    bot_place = function(b: any): (number?, number?, number?)
        if b.away or b.done ~= nil then return nil, nil, nil end
        local pose = core.craft.pose(b.id)
        if pose == nil then return nil, nil, nil end
        return pose.x, pose.y, pose.z
    end

    blast_bots = function(ti: number?, x: number, y: number, z: number)
        local r = if ti ~= nil then races[ti] else nil
        if r == nil then return end
        for _, b in r.bots do
            if not b.away and (b.x - x) ^ 2 + (b.z - z) ^ 2 < BLAST * BLAST then bot_spin(b, "the blue shell") end
        end
    end

    -- Along track ti's line from (x, z), `dist` metres on: from the nearest
    -- point on it, leg after leg. Nil where a leg is a loop's (a bullet
    -- flies no loop: it is let go before one) or the track has no line.
    rail = function(ti: number, x: number, z: number, dist: number): (number?, number?, number?, number?)
        local pts = lines[ti]
        if pts == nil then
            pts = line_of(ti)
            lines[ti] = pts
        end
        local n = #pts
        if n < 2 then return nil, nil, nil, nil end
        local best, bi, bt = math.huge, 1, 0
        for i = 1, n do
            local a, b = pts[i], pts[i % n + 1]
            local ax, az = b[1] - a[1], b[2] - a[2]
            local l2 = math.max(ax * ax + az * az, 1e-3)
            local t = math.clamp(((x - a[1]) * ax + (z - a[2]) * az) / l2, 0, 1)
            local d = (x - a[1] - ax * t) ^ 2 + (z - a[2] - az * t) ^ 2
            if d < best then best, bi, bt = d, i, t end
        end
        local i, t, left = bi, bt, dist
        for _ = 1, n do
            local a, b = pts[i], pts[i % n + 1]
            if a[3] == 1 or b[3] == 1 then return nil, nil, nil, nil end
            local ax, az = b[1] - a[1], b[2] - a[2]
            local len = math.max(math.sqrt(ax * ax + az * az), 1e-3)
            local can = (1 - t) * len
            if left <= can then
                local u = t + left / len
                -- Pulled to the line a little each step from where it was.
                local px, pz = a[1] + ax * u, a[2] + az * u
                local w = math.min(1, 0.25 + dist / 20)
                return x + (px - x) * w + ax / len * left * (1 - w), 0, z + (pz - z) * w + az / len * left * (1 - w),
                       math.atan2(ax, -az)
            end
            left -= can
            i, t = i % n + 1, 0
        end
        return nil, nil, nil, nil
    end

    -- A bot bumped: pushed, and its wheel left alone for a moment -- it does
    -- not snap back onto its line, it tries again shortly after.
    bot_bumped = function(b: any, vx: number, vy: number, vz: number)
        core.craft.push(b.id, vx, vy, vz)
        b.bumped_until = clock + 0.6 + 0.4 * math.random()
    end

    -- A bot's power-up, used as a player's is (use_item): from where it is,
    -- the way it faces, on its race's track.
    local function bot_use(b: Bot, r: Race, pose: any)
        local item = b.item :: string
        local x, y, z = pose.x, pose.y, pose.z
        local fx, fz = math.sin(pose.yaw), -math.cos(pose.yaw)
        local function thing(kind: string, tx: number, tz: number): number?
            local id = spawn_thing(kind, tx, ground(tx, y + 0.5, tz) or y, tz, -b.id)
            if id ~= nil then (things[id] :: Thing).track = r.ti end
            return id
        end
        if item == "boost" or item == "boost3" then
            core.craft.push(b.id, fx * 6, 0, fz * 6)
            core.play_sound(SND .. "boost", x, y + 1, z)
        elseif item == "star" then
            b.star = STAR
            core.craft.push(b.id, fx * 4, 0, fz * 4)
            core.play_sound(SND .. "star", x, y + 1, z)
        elseif item == "bolt" or item == "ink" then
            Sync.emit(r.ti, item, b.name)
            for q in r.members do
                local o = players[q]
                if o ~= nil and o.driving and o.race == r.ti then
                    tell(q, `fx {item}go {b.name}`)
                    if item == "bolt" then
                        if o.star <= 0 then
                            hit(q, o, `{b.name}'s lightning`)
                            o.slow = SLOW
                            zapped[`p{q}`] = clock
                            tell(q, `fx slow {SLOW}`)
                        end
                    else
                        tell(q, `fx ink {INK}`)
                    end
                end
            end
            if item == "bolt" then
                for _, o in r.bots do
                    if o ~= b and not o.away then bot_zap(o, `{b.name}'s lightning`) end
                end
                core.play_sound(SND .. "bolt", x, y + 2, z)
            end
        elseif item == "bullet" then
            b.bullet = BULLET
            core.play_sound(SND .. "boost", x, y + 1, z)
            core.ecs.model(b.id, BULLET_MODEL)
            core.ecs.wear(b.id, 6, 0, 0)
            if b.driver then core.ecs.visible(b.driver, false) end
        elseif item == "blue" then
            core.play_sound(SND .. "throw", x, y + 1, z)
            local far = Sync.far_leader(r.ti, b.name)
            local id = if far == nil then thing("blue", x, z) else nil
            if far ~= nil then Sync.emit(r.ti, "blue", b.name, far) end
            if id then
                core.ecs.set(id, "y", y + 2)
                local t = things[id] :: Thing
                local tp, tb = leader_of(r.ti, b.name)
                t.target, t.bot = tp, tb
            end
        elseif item == "banana" then
            core.play_sound(SND .. "throw", x, y + 1, z)
            local id = thing("banana", x - fx * 2.2, z - fz * 2.2)
            if id then
                table.insert(peels, id)
                if #peels > BANANAS then remove(peels[1]) end
            end
        else
            core.play_sound(SND .. "throw", x, y + 1, z)
            local id = thing(item, x + fx * 2.0, z + fz * 2.0)
            if id then
                local t = things[id] :: Thing
                t.vx, t.vz = fx * SHELL, fz * SHELL
                if item == "homing" then
                    local best = 100 * 100
                    for q in r.members do
                        local qs = players[q]
                        if qs ~= nil and qs.race == r.ti then
                            local dx, dz = qs.x - x, qs.z - z
                            local d2 = dx * dx + dz * dz
                            if d2 < best and dx * fx + dz * fz > 0 then best, t.target = d2, q end
                        end
                    end
                end
            end
        end
        core.log(string.format("track_game: %s used %s at %.1f %.1f", b.name, item, x, z))
    end

    -- Through a box: a power-up for a bot that has none, used one to four
    -- seconds later.
    local function bot_boxes(b: Bot, pose: any, of: number, ti: number)
        if not ITEMS_HERE then return end
        for _, bx in boxes do
            if bx.id and bx.back <= 0 and (bx.x - pose.x) ^ 2 + (bx.z - pose.z) ^ 2 < BOX_REACH ^ 2
                    and math.abs(bx.y :: number - pose.y) < 2.5 then
                bx.back = BOX_BACK
                core.ecs.set(bx.id, "y", bx.y :: number - 40)
                core.play_sound(SND .. "box", pose.x, pose.y + 1, pose.z)
                if b.item == nil then
                    local what = fit_item(roll(b.place, of), ti)
                    b.item, b.uses, b.use_at = what, USES[what] or 1, clock + 1 + 3 * math.random()
                end
            end
        end
    end

    -- A bot's wheel and throttle as its line wants them (bot_keys), then
    -- what is done to it: slow from the lightning, knocked, spinning, through
    -- with the race; its boxes and power-ups, a bullet's flight. In either
    -- room: a race's bots, and the Inferno's half of one (relay_step).
    function Sync.drive(b: Bot, r: Race, pose: any, dt: number, f: number, w: number, boost: number,
                        of: number): (number, number, number)
        b.speed = pose.speed
        b.star = math.max(0, b.star - dt)
        if b.slow ~= nil and b.slow > 0 then
            b.slow -= dt
            f = math.min(f, 0.55)   -- struck: slow, as a player is (SLOW)
        end
        if b.bumped_until ~= nil and clock < b.bumped_until then
            w = 0   -- knocked: carried on as it goes, its line tried again in a moment
        end
        if b.spin > 0 then
            b.spin = math.max(0, b.spin - dt)
            f, w, boost = 0, 0, 0
        end
        if b.done then
            f, boost = math.min(f, 0.6), 0
        else
            bot_boxes(b, pose, of, r.ti)
        end
        if b.item ~= nil and b.done == nil and clock >= b.use_at and b.spin <= 0 then
            bot_use(b, r, pose)
            b.uses -= 1
            if b.uses > 0 then b.use_at = clock + 0.6 else b.item = nil end
        end
        -- A bullet: flown along the line as a player's is, let go at
        -- its speed when it is out or a loop comes.
        if b.bullet ~= nil and b.bullet > 0 then
            b.bullet -= dt
            local nx, _, nz, yaw = (rail :: any)(r.ti, pose.x, pose.z, BULLET_SPEED * dt)   -- (the solver saw two of it)
            if nx == nil or b.bullet <= 0 then
                b.bullet = 0
                core.ecs.model(b.id, KART_MODEL)
                core.ecs.wear(b.id, 6, KART_MODEL, b.paint)
                if b.driver then core.ecs.visible(b.driver, true) end
            else
                core.craft.place(b.id, nx, ground(nx, pose.y + 2, nz :: number) or pose.y, nz :: number,
                                 yaw :: number, BULLET_SPEED)
                b.x, b.z, b.since_point = nx, nz :: number, clock
                f, w, boost = 1, 0, 0
            end
        end
        return f, w, boost
    end

    -- Driven right away from the track -- OFF_TRACK metres from its line, out
    -- along the paddock's ways (ground a lap may cross, so not put back on
    -- the road) -- is going back to the pits: out of the race, or the lap on
    -- one's own stopped. A track with no line (a player's) has nothing to say.
    local OFF_TRACK = 25
    local function from_line(ti: number, x: number, z: number): number?
        local pts = lines[ti]
        if pts == nil then
            pts = line_of(ti)
            lines[ti] = pts
        end
        if #pts < 2 then return nil end
        local best = math.huge
        for i = 1, #pts do
            local a, b = pts[i], pts[i % #pts + 1]
            local ax, az = b[1] - a[1], b[2] - a[2]
            local l2 = math.max(ax * ax + az * az, 1e-3)
            local t = math.clamp(((x - a[1]) * ax + (z - a[2]) * az) / l2, 0, 1)
            best = math.min(best, (x - a[1] - ax * t) ^ 2 + (z - a[2] - az * t) ^ 2)
        end
        return math.sqrt(best)
    end
    local function to_the_pits(dt: number)
        for p, s in players do
            local ti = s.race or (if s.lapping or s.armed then s.track else nil)
            if ti == nil or not s.driving or s.held > 0 then continue end
            local r = if s.race ~= nil then races[s.race] else nil
            if r ~= nil and r.state == "lobby" then continue end   -- waiting at the line, not racing
            local d = from_line(ti, s.x, s.z)
            if d ~= nil and d > OFF_TRACK then
                if r ~= nil then Pod.leave(r, p) end
                s.race, s.armed, s.lapping = nil, false, false
                tell(p, "lapstop")
                core.notice(p, if r ~= nil then "Off the track: out of the race" else "Off the track: lap stopped")
                core.log(string.format("track_game: %s left %s, %.0f m off its line", s.name, track_name(ti), d))
            end
        end
    end

    -- The race each tick: the lobby's members, the count, the bots driving
    -- and lapping, the places, and the end.
    local function race_step(dt: number)
        to_the_pits(dt)
        Pod.step()
        -- The fast food's drive-through (track_core), in the lane x 90..92: a
        -- kart stopped by the menu board orders, at the window under the
        -- canopy collects. Said once when it stops there, and "away" when it
        -- leaves; track_core does the rest.
        for p, s in players do
            local at: string? = nil
            if s.driving and s.race == nil and s.x >= 89.6 and s.x <= 93.4 then
                if s.z >= -30 and s.z <= -23.5 then at = "board"
                elseif s.z >= -22.5 and s.z <= -17.5 then at = "window" end
            end
            -- gone only once well clear of the lane: a kart braked to a stop
            -- rolls back a little
            local near = s.driving and s.x >= 87 and s.x <= 96 and s.z >= -34 and s.z <= -14
            if not near and s.food ~= nil then
                core.event.emit("track_core:drive", { player = p, at = "away" })
                s.food = nil
            elseif at ~= nil and at ~= s.food and math.sqrt(s.vx * s.vx + s.vz * s.vz) < 2.5 then
                core.event.emit("track_core:drive", { player = p, at = at })
                s.food = at
            end
        end
        for ti, r in races do
            for q in r.members do
                local s = players[q]
                -- On foot is out, but not once it is over: one sent back
                -- from the Inferno for the podium arrives on foot.
                if s == nil or (not s.driving and r.ended == nil) then
                    Pod.leave(r, q)
                    if s ~= nil then s.race, s.armed = nil, false end
                end
            end
            if next(r.members) == nil and next(r.away) == nil and next(r.gone or {}) == nil then
                end_race(r)
                continue
            end
            local sync = TRACKS[ti].key == "inferno"
            if sync then Sync.take(ti) end
            if r.state == "lobby" then
                local n, ready = 0, 0
                for _, m in r.members do
                    n += 1
                    if m.ready then ready += 1 end
                end
                if n >= 2 and ready == n then
                    for q in r.members do close_menu(q) end
                    start_race(r)
                end
                continue
            end
            if r.state == "count" and clock >= r.go then
                r.state = "run"
                -- Its stuck check from the go: held still for the count, a
                -- bot counted itself stuck at once and backed off the grid.
                for _, b in r.bots do
                    b.checked, b.was_x, b.was_z, b.since_point = clock, b.x, b.z, clock
                end
            end

            -- The bots: driving once the count is out, crossing the lines.
            local gates = TRACKS[ti].gates
            for _, b in r.bots do
                if b.away then
                    -- Out of D again (relay_step there said "back ..."): made
                    -- again here, as it went, going on along its line.
                    local v = core.shared_storage_get(bot_key(ti, b.n))
                    if string.sub(v, 1, 5) == "back " then
                        local w = string.split(string.sub(v, 6), " ")
                        local y, z = tonumber(w[2]) or GROUND, tonumber(w[3]) or -28
                        local nb = make_bot(b.n, b.path, FRAME_TRACK + 1.5, y, z, math.pi / 2, b.top, b.paint,
                                            tonumber(w[1]) or 10)
                        if nb ~= nil then
                            b.id, b.driver, b.engine = nb.id, nb.driver, nb.engine
                            b.laps, b.next = tonumber(w[4]) or b.laps, tonumber(w[5]) or b.next
                            b.lapping, b.point = w[6] == "1", tonumber(w[7]) or b.point
                            b.x, b.z, b.was_x, b.was_z = FRAME_TRACK + 1.5, z, FRAME_TRACK + 1.5, z
                            b.since_point, b.off, b.away = clock, 0, false
                            b.item = nil
                            Sync.bot_item(b, w)
                            core.log(`track_game: {b.name} back from the Inferno`)
                        end
                        core.shared_storage_set(bot_key(ti, b.n), "")
                    end
                    continue
                end
                local pose = core.craft.pose(b.id)
                if pose == nil then continue end
                local bm = b.engine
                if bm then
                    MOTOR.set(bm, pose.x, pose.y, pose.z, math.abs(pose.speed) / KART.sprint)
                end
                -- A bot that has finished drives on, slower and with no items,
                -- until the players are through: stopped past the line, it was
                -- a wall across the road for whoever was on their last lap.
                if r.state ~= "run" or r.ended ~= nil then
                    core.craft.keys(b.id, 0, 0, 0, 0)
                    b.x, b.z = pose.x, pose.z
                    continue
                end
                local px, pz = b.x, b.z
                if bot_recover(b, pose, dt) then continue end
                -- Into the Inferno through frame A (the Inferno track): over to
                -- that room (relay_step there), back out of D later.
                if b.inferno and px > FRAME_TRACK and pose.x <= FRAME_TRACK and pose.z >= A_Z[1] and pose.z <= A_Z[2] then
                    bot_send(b, ti, "in", pose)
                    continue
                end
                -- The portal track's pair (PORTAL_TRACK): a machine goes
                -- through no portal, so a bot driven into the first is put
                -- out of the second, as a player's kart comes out.
                if TRACKS[ti].key == "portal" and PORTAL_TRACK[1].id >= 0 and PORTAL_TRACK[2].id >= 0
                    and crossed(PORTAL_TRACK[1].g, px, pz, pose.x, pose.z) ~= nil then
                    local a, o = PORTAL_TRACK[1].g, PORTAL_TRACK[2].g
                    local into = (if a.axis == "z" then pose.x else pose.z) - a.from
                    local along = o.at + 0.5 + o.dir * 1.5
                    local across = o.from + math.clamp(into, 0.5, o.to - o.from + 0.5)
                    local ox, oz = if o.axis == "z" then across else along, if o.axis == "z" then along else across
                    local yaw = if o.axis == "z" then math.atan2(0, -o.dir) else math.atan2(o.dir, 0)
                    -- b.x, b.z left where it went in: bot_keys sees the jump
                    -- next tick and goes on from the line's leg ahead.
                    core.craft.place(b.id, ox, o.y or GROUND, oz, yaw, math.max(pose.speed, 0))
                    core.craft.keys(b.id, 1, 0, 0, 0)
                    continue
                end
                local others: { { number } } = {}
                for _, o in r.bots do
                    if o ~= b then table.insert(others, { o.x, o.z, o.speed }) end
                end
                for q in r.members do
                    local qs = players[q]
                    if qs ~= nil and qs.race == ti then
                        table.insert(others, { qs.x, qs.z, math.sqrt(qs.vx * qs.vx + qs.vz * qs.vz) })
                    end
                end
                local f, w, boost = bot_keys(b, pose, dt, others)
                f, w, boost = Sync.drive(b, r, pose, dt, f, w, boost, 1 + #r.bots)
                core.craft.keys(b.id, f, w, boost, 0)
                local g = gates[b.next]
                local moved = math.abs(pose.x - px) + math.abs(pose.z - pz)
                if g ~= nil and moved < 20 and crossed(g, px, pz, pose.x, pose.z) ~= nil then
                    if b.next == 1 then
                        if b.lapping and b.done == nil then
                            b.laps += 1
                            if b.laps >= RACE_LAPS then
                                b.done = clock
                                finish(r, b.name, nil)
                            end
                        end
                        b.lapping = true
                    end
                    b.next = b.next % #gates + 1
                end
            end

            -- Players who have driven their laps.
            for q in r.members do
                local s = players[q]
                if s ~= nil and s.race == ti and s.laps >= RACE_LAPS then
                    finish(r, s.name, q)
                    s.race, s.armed, s.lapping = nil, false, false
                    tell(q, "racelap 0 0")
                end
            end

            -- The places, four times a second: laps, then lines, then how
            -- near the next one; whoever has finished by the order they did.
            r.sent -= dt
            if r.sent <= 0 then
                r.sent = 0.25
                Sync.order(r, ti, gates)
            end

            -- The end: when every player is through -- the race is theirs to
            -- finish. The bots still out come after them in the order they
            -- were running in; the order to everybody in it, and the bots
            -- gone a few seconds later.
            local first = r.order[1]
            if r.state == "run" and r.ended == nil and first ~= nil and clock - r.go - first.t > RACE_AFTER_FIRST then
                -- Time: whoever is still driving is out, by how far they got.
                local late = {}
                for q in r.members do
                    local s = players[q]
                    if s ~= nil and s.race == ti then
                        local passed = if not s.lapping then 0 elseif s.next == 1 then #gates else s.next - 1
                        table.insert(late, { name = s.name, run = s.laps * #gates + passed,
                                             lap = math.min(s.laps + 1, RACE_LAPS) })
                        s.race, s.armed, s.lapping = nil, false, false
                        tell(q, "racelap 0 0")
                        core.notice(q, "Time is up")
                    end
                end
                -- and in the other room, by how far round it last said (Sync)
                local peer: { [string]: { string } } = if sync then Sync.read("in", ti) else {}
                for name in r.away do
                    local e = peer[name]
                    if e ~= nil then
                        local laps, nxt = tonumber(e[5]) or 0, tonumber(e[6]) or 1
                        local passed = if e[7] ~= "1" then 0 elseif nxt == 1 then #gates else nxt - 1
                        table.insert(late, { name = name, run = laps * #gates + passed,
                                             lap = math.min(laps + 1, RACE_LAPS) })
                    end
                end
                r.late = late
                -- in the other room: out with the rest, the podium kept for them
                local gone = r.gone or {}
                for name in r.away do gone[name] = clock end
                r.gone, r.away = gone, {}
            end
            local racing = false
            for q in r.members do
                local s = players[q]
                if s ~= nil and s.race == ti then racing = true end
            end
            for name, since in r.away do
                if clock - since > 180 then r.away[name] = nil else racing = true end
            end
            if not racing and r.state == "run" and r.ended == nil then
                r.ended = clock
                local lines = { `Race on {track_name(ti)}:` }
                for k, row in r.order do
                    table.insert(lines, string.format("%s %s  %.2f s", ordinal(k), row.name, row.t))
                end
                -- Still out: the bots, and the players the time ran out on.
                type Out = { name: string, run: number, lap: number }
                local out: { Out } = {}
                for _, b in r.bots do
                    if b.done == nil then
                        local passed = if not b.lapping then 0 elseif b.next == 1 then #gates else b.next - 1
                        table.insert(out, { name = b.name, run = b.laps * #gates + passed,
                                            lap = math.min(b.laps + 1, RACE_LAPS) })
                        b.done = clock   -- placed, not "did not finish"
                    end
                end
                for _, l in r.late or {} do table.insert(out, l) end
                table.sort(out, function(a: Out, c: Out): boolean return a.run > c.run end)
                for k, o in out do
                    table.insert(lines, `{ordinal(#r.order + k)} {o.name}  (lap {o.lap})`)
                end
                -- And the board on everybody's screen: "results" and a place,
                -- a name and a time (or the lap a bot was on) for each.
                local rows = {}
                for k, row in r.order do table.insert(rows, string.format("%d %s %.2f", k, row.name, row.t)) end
                for k, o in out do
                    table.insert(rows, string.format("%d %s -%d", #r.order + k, o.name, o.lap))
                end
                for q in r.members do
                    for _, l in lines do core.chat(q, l) end
                    tell(q, "pos 0 0")
                    tell(q, "results " .. table.concat(rows, ";"))
                end
                r.board = table.concat(rows, ";")
                -- and to whoever is in the Inferno's half (Sync)
                if sync then
                    core.shared_storage_set(Sync.key("res", ti),
                                            string.format("%d%d|%s", ti, math.floor(clock * 1000), table.concat(rows, ";")))
                end
                local names = {}
                for _, row in r.order do table.insert(names, row.name) end
                for _, o in out do table.insert(names, o.name) end
                Pod.show(r, names)
            end
            -- A while longer with the podium to look at, and for whoever
            -- was in the other room when it ended to come back to it (two
            -- minutes at most).
            if r.ended ~= nil and clock - r.ended > (if r.podium ~= nil then Pod.FOR else 5)
                and clock >= (r.view_until or 0) then
                local waiting = false
                local gone = r.gone or {}
                for name, since in gone do
                    if r.podium ~= nil and clock - since < 120 then waiting = true else gone[name] = nil end
                end
                if not waiting then end_race(r) end
            end
        end
    end

    -- What sync.luau needs of this file, all there by now.
    Sync.c = { TRACKS = TRACKS, INFERNO = INFERNO, players = players, races = races, things = things,
               zapped = zapped, tell = tell, hit = hit, bot_zap = bot_zap, spawn_thing = spawn_thing,
               INK = INK, SLOW = SLOW, GROUND = GROUND, RACE_LAPS = RACE_LAPS,
               FRAME_INFERNO = FRAME_INFERNO, FRAME_TRACK = FRAME_TRACK,
               now = function(): number return clock end,
               -- The Inferno's: a racer there sent to the track's room for
               -- the podium (Sync.relay), out of the kart -- which stays
               -- nowhere, the paddock has its own -- and "podium <track>"
               -- carried, which arriving there reads.
               to_podium = function(p: number, s: Racer, ti: number)
                   if s.driving then
                       core.body_drive(p, 0, 0, 0, 0, FOOT.width, 0)
                       core.body_movement(p, FOOT.walk, FOOT.sprint, FOOT.fly, FOOT.jump, FOOT.gravity)
                       core.body_model(p, ROBOT_MODEL)
                       s.driving, s.lapping, s.held, s.armed, s.bullet = false, false, 0, false, 0
                       s.items, s.boost, s.star, s.spin, s.slow = {}, 0, 0, 0, 0
                       tell(p, "items")
                       tell(p, "fx clear")
                       tell(p, "kart 0")
                       dress_kart(p, s)
                   end
                   core.player_carry(p, `podium {ti}`)
                   local room = core.portal_room(1)   -- C: onto the track's D
                   if room == "" or not core.room_send(p, room) then
                       core.log(`track_game: {s.name} not sent to the podium ({room})`)
                   end
               end }
    if not INFERNO then Sync.forget() end

    -- The Inferno's room: the bots of a race on the Inferno track while they
    -- drive its half -- in out of B as the track's room sent them ("in ..."),
    -- round its caverns on the track's line, over its lines, and back out of C
    -- to the track's room ("back ..."). "end": the race is over, gone.
    -- (In Sync, by key: this chunk is at Luau's 200 locals.)
    local function relay_step(dt: number)
        local relayed: { [string]: Bot } = Sync.relayed
        for ti, tr in TRACKS do
            if tr.key ~= "inferno" then continue end
            local gates = tr.gates
            for n = 1, RACE_BOTS do
                local key = bot_key(ti, n)
                local b = relayed[key]
                local v = core.shared_storage_get(key)
                if b == nil and string.sub(v, 1, 3) == "in " then
                    local w = string.split(string.sub(v, 4), " ")
                    local y, z = tonumber(w[2]) or GROUND, tonumber(w[3]) or -4.5
                    local x = FRAME_INFERNO - 1.5
                    local nb = make_bot(n, line_of(ti), x, y, z, -math.pi / 2, tonumber(w[9]) or KART.sprint,
                                        tonumber(w[8]) or 0, tonumber(w[1]) or 10)
                    if nb ~= nil then
                        nb.laps, nb.next = tonumber(w[4]) or 0, tonumber(w[5]) or 2
                        nb.lapping, nb.point = w[6] == "1", tonumber(w[7]) or 2
                        nb.name = w[10] or nb.name
                        Sync.bot_item(nb, w)
                        relayed[key] = nb
                        core.log(`track_game: {nb.name} drives the Inferno's half`)
                    end
                    core.shared_storage_set(key, "here")
                elseif b ~= nil and v == "end" then
                    remove_bot(b)
                    relayed[key] = nil
                    core.shared_storage_set(key, "")
                end
            end
            -- The race here (Sync): the bots driving this half and the racers
            -- in it now, so a shell, a bump, a box or the lightning finds them
            -- as in the track's room.
            local bots, members = {}, {}
            for _, b in relayed do table.insert(bots, b) end
            for q, qs in players do
                if qs.race == ti and qs.driving then members[q] = { ready = true } end
            end
            local r = races[ti]
            if #bots == 0 and next(members) == nil then
                races[ti], r = nil, nil
            else
                if r == nil then
                    r = { ti = ti, mode = "relay", state = "run", members = {}, bots = {}, go = 0, order = {},
                          sent = 0, away = {} } :: Race
                    races[ti] = r
                end
                local rr = r :: Race
                rr.members, rr.bots = members, bots
            end
            for key, b in relayed do
                local pose = core.craft.pose(b.id)
                if pose == nil then
                    relayed[key] = nil
                    continue
                end
                local bm = b.engine
                if bm then
                    MOTOR.set(bm, pose.x, pose.y, pose.z, math.abs(pose.speed) / KART.sprint)
                end
                local px, pz = b.x, b.z
                if bot_recover(b, pose, dt) then continue end
                -- Out through C: back to the track's room.
                if px < FRAME_INFERNO and pose.x >= FRAME_INFERNO and pose.z >= D_Z[1] and pose.z <= D_Z[2] then
                    core.shared_storage_set(key, `back {bot_state(b, pose)}`)
                    remove_bot(b)
                    relayed[key] = nil
                    core.log(`track_game: {b.name} drove out of the Inferno`)
                    continue
                end
                local others: { { number } } = {}
                for _, o in bots do
                    if o ~= b then table.insert(others, { o.x, o.z, o.speed }) end
                end
                for q in members do
                    local qs = players[q] :: Racer
                    table.insert(others, { qs.x, qs.z, math.sqrt(qs.vx * qs.vx + qs.vz * qs.vz) })
                end
                local f, w, boost = bot_keys(b, pose, dt, others)
                if r ~= nil then f, w, boost = Sync.drive(b, r, pose, dt, f, w, boost, 1 + RACE_BOTS) end
                core.craft.keys(b.id, f, w, boost, 0)
                local g = gates[b.next]
                if g ~= nil and here(g) and crossed(g, px, pz, pose.x, pose.z) ~= nil then
                    b.next = b.next % #gates + 1
                end
            end
            Sync.take(ti)
            Sync.relay(ti, r, dt)
        end
    end

    -- Space at a start line (the client's "line"): the menu.
    at_line = function(p: number)
        local s = players[p]
        if s == nil or not s.driving or s.held > 0 then return end
        local x, _, z = core.player_pos(p)
        if x == nil then return end
        local ti = line_here(x, z :: number)
        if ti == nil then return end
        if s.race ~= nil then
            local r = races[s.race]
            if r ~= nil and r.state ~= "lobby" then return end   -- racing: Space is a hop
        end
        show_menu(p, ti)
    end

    local function menu_click(p: number, id: string)
        local s = players[p]
        if s == nil or not s.driving then close_menu(p) return end
        local x, _, z = core.player_pos(p)
        local ti = if x ~= nil then line_here(x, z :: number) else nil
        if id == "close" or id == "core:esc" or ti == nil then
            close_menu(p)
            return
        end
        local r = races[ti]
        -- Waiting in another track's lobby: out of it first.
        if s.race ~= nil and s.race ~= ti and races[s.race] ~= nil then
            Pod.leave(races[s.race], p)
            s.race = nil
        end
        if id == "solo" then
            -- Out of the race's members: waiting in its lobby, or through
            -- with it and lapping on their own now -- whose camera the podium
            -- took mid-lap when the last racer came in.
            if r ~= nil and r.members[p] ~= nil and (r.state == "lobby" or s.race ~= ti) then
                r.members[p] = nil
            end
            close_menu(p)
            solo(p, s, ti)
        elseif id == "bots" and (r == nil or r.state == "lobby") and TRACKS[ti].line ~= nil
            and (all_here(ti) or TRACKS[ti].key == "inferno") then
            if r ~= nil then r.members[p] = nil end
            if r ~= nil and next(r.members) ~= nil then
                show_menu(p, ti)   -- others are waiting there: not a race of theirs
                return
            end
            close_menu(p)
            local nr: Race = { ti = ti, mode = "bots", state = "lobby", members = { [p] = { ready = true } }, bots = {},
                               go = 0, order = {}, sent = 0, away = {} }
            races[ti] = nr
            s.race = ti
            start_race(nr)
        elseif id == "wait" and (r == nil or r.state == "lobby") then
            if r == nil then
                r = { ti = ti, mode = "players", state = "lobby", members = {}, bots = {}, go = 0, order = {}, sent = 0,
                      away = {} } :: Race
                races[ti] = r
            end
            (r :: Race).members[p] = { ready = false }
            s.race = ti
            for q in (r :: Race).members do show_menu(q, ti) end
        elseif id == "ready" and r ~= nil and r.members[p] ~= nil then
            r.members[p].ready = not r.members[p].ready
            for q in r.members do show_menu(q, ti) end
        elseif id == "leave" and r ~= nil and r.members[p] ~= nil then
            r.members[p] = nil
            s.race = nil
            close_menu(p)
            for q in r.members do show_menu(q, ti) end
        end
    end

    core.event.on("core:net_message", function(ev)
        if ev.text == "off" then
            get_out(ev.player :: number)
        elseif ev.text == "respawn" then
            respawn(ev.player :: number)
        elseif ev.text == "use" or ev.text == "use back" then
            use_item(ev.player :: number, ev.text == "use back")
        elseif string.sub(ev.text, 1, 5) == "pick " then
            pcall(core.event.emit, "track_core:pick", { player = ev.player, what = string.sub(ev.text, 6) })
        elseif ev.text == "line" then
            at_line(ev.player :: number)
        end
    end)

    -- The garage: the panel, and a click on it changes the kart at once --
    -- on the road too, for everybody to see -- and keeps it.
    core.command("garage", "-- the colours and the parts of your kart")
    core.command("ghost", "[record|mine|NAME|off] -- which ghost kart drives your laps")
    core.command("laps", "-- everybody's best lap on the track you last drove")
    core.command("track", "<start|ring|grand|inferno|loops|portal|power KIND|kart> -- quick jump or power-up", "admin")
    core.event.on("core:command", function(ev)
        local s = players[ev.player]
        if s == nil then
            return
        end
        if ev.name == "track" then
            local w = string.split(string.gsub(ev.args, "^%s+", ""), " ")
            local verb = string.lower(w[1] or "")
            if verb == "kart" then
                if INFERNO then
                    core.chat(ev.player, "No karts in the Inferno.")
                else
                    core.give_item(ev.player, "track_core:kart", 1)
                    core.notice(ev.player, "Kart given.")
                end
                return
            elseif verb == "power" then
                local kind = string.lower(w[2] or "")
                local valid = false
                for _, r in ROLL do if r[1] == kind then valid = true end end
                if not ITEMS_HERE then
                    core.chat(ev.player, "No power-ups in this room.")
                elseif not s.driving then
                    core.chat(ev.player, "Get in a kart first.")
                elseif not valid then
                    core.chat(ev.player, "/track power boost|boost3|banana|shell|homing|ink|star|bolt")
                else
                    table.insert(s.items, 1, { what = kind, uses = USES[kind] or 1, ready = clock })
                    while #s.items > HOLD do table.remove(s.items) end
                    tell_items(ev.player, s)
                    core.notice(ev.player, `Power-up: {kind}`)
                end
                return
            end
            local want = if verb == "start" then "" else verb
            for _, tr in TRACKS do
                if tr.key == want then
                    for _, g in tr.gates do
                        if here(g) then
                            local mid = (g.from + g.to + 1) / 2
                            local line = g.at + 0.5 - g.dir * 3
                            local px, pz, lx, lz = mid, line, 0, g.dir
                            if g.axis == "x" then px, pz, lx, lz = line, mid, g.dir, 0 end
                            core.player_place(ev.player, px, g.y or GROUND, pz, lx, 0, lz)
                            s.skip, s.off = 3, 0
                            return
                        end
                    end
                    core.chat(ev.player, `Track '{verb}' is in the other room.`)
                    return
                end
            end
            core.chat(ev.player, "/track <start|ring|grand|inferno|loops|portal|power KIND|kart>")
            return
        elseif ev.name == "garage" then
            show_garage(ev.player, s)
        elseif ev.name == "ghost" then
            local word = string.match(ev.args, "^%s*(%S*)") or ""
            local ti = s.track or 1
            if word == "" then
                core.chat(ev.player, `Ghost: {pick_of(s.name)}. /ghost record, mine, a player's name or off`)
                return
            end
            local low = string.lower(word)
            if low ~= "record" and low ~= "mine" and low ~= "off" then
                if own_ghost(ti, word) == nil then
                    core.chat(ev.player, `No ghost of {word} on this track`)
                    return
                end
            else
                word = low
            end
            ghost_pick[s.name] = word
            core.storage_set(`ghostpick:{s.name}`, word)
            if word == "mine" and own_ghost(ti, s.name) == nil then
                core.chat(ev.player, "Ghost: mine, from your next whole lap on this track")
            else
                core.chat(ev.player, `Ghost: {word}`)
            end
            send_ghost(ev.player, s)
        elseif ev.name == "laps" then
            local ti = s.track or 1
            local w = string.split(fastest(ti, 150), " ")
            if #w < 2 then
                core.chat(ev.player, "Nobody has lapped this track yet")
                return
            end
            -- The first ten, and the player's own place if further down.
            for k = 1, #w - 1, 2 do
                local n = (k + 1) // 2
                if n > 10 and w[k] ~= s.name then
                    continue
                end
                local ghost = if own_ghost(ti, w[k]) ~= nil then ", ghost" else ""
                core.chat(ev.player, `{n}. {w[k]} {w[k + 1]} s{ghost}`)
            end
        end
    end)
    core.event.on("core:ui_click", function(ev)
        local p = ev.player
        local s = players[p]
        if ev.panel == race_panel(p) then
            menu_click(p, ev.id)
            return
        end
        if ev.panel ~= garage_panel(p) or s == nil then
            return
        end
        if ev.id == "close" or ev.id == "core:esc" then
            core.ui_show(ev.panel, false, p)
            return
        end
        local g = kart_of(s.name)
        local what, i, way = string.match(ev.id, "^([cp])(%d)([%+%-])$")
        local list, n = if what == "c" then g.paint else g.part, tonumber(i)
        if what == nil or list[n :: number] == nil then
            return
        end
        local count = if what == "c" then #DYES else #PARTS[n :: number].variants
        list[n :: number] = (list[n :: number] + (if way == "+" then 1 else count)) % (count + 1)
        core.shared_storage_set(`kart:{s.name}`, garage_words(g))
        dress_kart(p, s)
        show_garage(p, s)
    end)

    -- The track editor picking from afar (track_core): where the camera is
    -- held and what the HUD says, to the player's machine. The Inferno runs
    -- this mod without track_core, and there the event was never declared.
    pcall(core.event.on, "track_core:pick_view", function(ev: EventPayload)
        tell(ev.player, `pick {ev.text}`)
    end, nil)

    -- The engines (MOTOR): one going round each kart driven, moved with it
    -- every tick, as loud standing as flat out (MOTOR.GAIN), its revs up
    -- with the speed. Begun once
    -- the start's sound has caught (engine_from), stopped when the driver gets
    -- out or goes.
    -- And the tyres (tools/make_kart_sounds.py's skid): a loop for each kart
    -- sliding sideways faster than SKID_FROM m/s, louder the more it slides.
    local SKID_FROM, SKID_FULL, SKID_GAIN = 2.0, 6.0, 0.5
    type Engine = { motor: Motor, x: number, z: number, speed: number, skid: number, skid_held: number }
    local engines: { [number]: Engine } = {}
    local function engines_step(dt: number)
        for p, e in engines do
            local s = players[p]
            if s == nil or not s.driving then
                MOTOR.stop(e.motor)
                if e.skid ~= 0 then core.sound_loop_stop(e.skid) end
                engines[p] = nil
            end
        end
        for p, s in players do
            local x, y, z = core.player_pos(p)
            if s.driving and x and y and z then
                local e = engines[p]
                if e == nil then
                    if clock >= (engine_from[p] or 0) then
                        engine_from[p] = nil
                        engines[p] = { motor = MOTOR.start(x, y, z, MOTOR.GAIN), x = x, z = z, speed = 0, skid = 0, skid_held = 0 }
                    end
                else
                    -- How fast over the ground, eased: a crossing that puts
                    -- the kart somewhere else is not a burst of speed.
                    local vx = if dt > 0 then (x - e.x) / dt else 0
                    local vz = if dt > 0 then (z - e.z) / dt else 0
                    local got = math.sqrt(vx * vx + vz * vz)
                    if got > 40 then vx, vz, got = 0, 0, e.speed end
                    e.speed += (got - e.speed) * math.min(1, dt * 4)
                    e.x, e.z = x, z
                    MOTOR.set(e.motor, x, y, z, e.speed / KART.sprint)

                    -- Sideways: the speed across the way the kart points.
                    local lx, _, lz = core.player_look(p)
                    local side = 0
                    if lx and lz then
                        local n = math.sqrt(lx * lx + lz * lz)
                        if n > 0.01 then side = math.abs(vx * lz / n - vz * lx / n) end
                    end
                    if side > SKID_FROM and e.speed > 5 then
                        e.skid_held = 0.15   -- a moment over, so a slide is one sound
                        local g = SKID_GAIN * math.min(1, (side - SKID_FROM) / (SKID_FULL - SKID_FROM) + 0.3)
                        g = math.floor(g * 100) / 100
                        if e.skid == 0 then
                            e.skid = core.sound_loop(SND .. "skid", x, y + 0.3, z, 24, g)
                        else
                            core.sound_loop_move(e.skid, x, y + 0.3, z)
                            core.sound_loop_gain(e.skid, g)
                        end
                    elseif e.skid ~= 0 then
                        e.skid_held -= dt
                        if e.skid_held <= 0 then
                            core.sound_loop_stop(e.skid)
                            e.skid = 0
                        else
                            core.sound_loop_move(e.skid, x, y + 0.3, z)
                        end
                    end
                end
            end
        end
    end

    function server_step(dt: number)
        local present = {}
        for _, p in core.players() do
            present[p] = true
            local x, y, z = core.player_pos(p)
            local s = players[p]
            if x == nil then
                -- not placed yet
            elseif s == nil then
                local name = core.player_name(p)
                for i = 1, #TRACKS do
                    local kept = tonumber(core.storage_get(`{stored(i, "best")}:{name}`))
                    if kept ~= nil and (bests[i][name] == nil or kept < bests[i][name]) then
                        bests[i][name] = kept
                    end
                end
                players[p] = { x = x, y = y, z = z, track = nil, next = 1, lapping = false,
                               started = 0, name = name, held = 0, driving = false, off = 0, skip = 0,
                               items = {}, boost = 0, star = 0, spin = 0, slow = 0,
                               speeds = `{KART.walk} {KART.sprint} {KART.accel}`,
                               laps = 0, place = 0, of = 0, vx = 0, vz = 0, rec_at = -1 }
                tell_looks(p)

                -- Driven in from the other room, still in the kart and on a
                -- lap (core.player_carried): the lap goes on here. Or in a kart
                -- and on no lap ("kart 0 ..."): got into in the Inferno by
                -- somebody who walked in there, and a kart all the same.
                local c = string.split(core.player_carried(p), " ")
                local ti = tonumber(c[2]) or 0
                if c[1] == "kart" then
                    local racer = players[p] :: Racer
                    racer.driving, racer.skip = true, 3
                    for what, uses in string.gmatch(c[6] or "", "(%w+):(%d+)") do
                        if #racer.items < HOLD then
                            table.insert(racer.items, { what = what, uses = tonumber(uses) :: number, ready = clock })
                        end
                    end
                    if #racer.items > 0 then tell_items(p, racer) end
                    -- In a race (races): still in it, back from the other room.
                    local rid = tonumber(c[8]) or 0
                    if rid > 0 then
                        racer.race, racer.armed = rid, true
                        race_back(p, racer, rid)
                    end
                    -- Or through with one still on: its board and podium.
                    local fin = tonumber(c[9]) or 0
                    if fin > 0 then
                        racer.fin = fin
                        if INFERNO then Sync.arrive(name, fin) end
                        race_back(p, racer, fin)
                    end
                    tell(p, "kart 1")
                    garage[racer.name] = nil   -- it may have changed in the room they came from
                    dress_kart(p, racer)
                    if TRACKS[ti] ~= nil then
                        local gates = TRACKS[ti].gates
                        racer.track = ti
                        racer.next = math.clamp(tonumber(c[3]) or 1, 1, #gates)
                        racer.lapping = c[4] == "1"
                        racer.started = clock - (tonumber(c[5]) or 0)
                        racer.laps = tonumber(c[7]) or 0
                        -- Back in the room with the start line on the same lap:
                        -- the part recorded here before going on, so the lap
                        -- ends with its start and can be kept as a ghost.
                        local pr = pending[name]
                        if racer.lapping and pr ~= nil and pr.track == ti and here(gates[1])
                            and pr.last <= clock - racer.started then
                            rec[name], pending[name] = pr, nil
                        end
                        tell_track(p, ti, name)
                        if racer.lapping then
                            local passed = if racer.next == 1 then #gates - 1 else racer.next - 2
                            tell(p, string.format("run %.3f %d", clock - racer.started, passed))
                        end
                        core.log(`track_game: {name} drives in, lapping {TRACKS[ti].key}`)
                    else
                        if not INFERNO then tell_track(p, 1, name) end
                        core.log(`track_game: {name} drives in, on no lap`)
                    end
                elseif c[1] == "podium" then
                    -- Sent from the Inferno for the prize-giving (Sync.relay):
                    -- on foot, the camera on the podium.
                    core.player_carry(p, "")
                    tell(p, "kart 0")
                    local racer = players[p] :: Racer
                    racer.fin = ti
                    if TRACKS[ti] ~= nil then tell_track(p, ti, name) end   -- its HUD, the board in it
                    race_back(p, racer, ti)
                    core.log(`track_game: {name} back for the podium of {track_name(ti)}`)
                else
                    -- On foot, and this machine's copy of the mod may still
                    -- think it drives: it last heard "kart 1" here before the
                    -- kart left for the other room, and was drawing its own
                    -- body as a kart after walking back.
                    tell(p, "kart 0")
                    if not INFERNO then
                        -- In the Inferno only a driver has a track: somebody
                        -- who walked in from the sandbox is shown none.
                        tell_track(p, 1, name)
                    end
                end
                if bests[1][name] ~= nil then
                    core.log(string.format("track_game: %s is back, best %.3f s", name, bests[1][name]))
                end
            elseif s.held > 0 then
                -- The countdown: a line for each whole second, and the body let
                -- go at zero. Positions still move with it, so a body nudged by
                -- its arrival is not counted as having crossed anything.
                local was = math.ceil(s.held)
                s.held -= dt
                if s.held <= 0 then
                    release(p)
                    if not s.quiet then tell(p, "count 0") end
                    s.quiet = nil
                elseif math.ceil(s.held) < was and not s.quiet then
                    tell(p, `count {math.ceil(s.held)}`)
                end
                s.x, s.y, s.z = x, y, z
            elseif not s.driving then
                -- A lap is driven. Somebody who got out and walked over the
                -- line has not crossed it, and their kart is where they left
                -- it.
                s.x, s.y, s.z = x, y, z
            elseif s.skip > 0 then
                -- Just put somewhere by the server (a respawn): nothing is
                -- crossed or left on the way there.
                s.skip -= 1
                s.x, s.y, s.z = x, y, z
            else
                -- A step longer than anyone runs in one is a portal or a
                -- correction, not a run across a line.
                local moved = math.abs(x - s.x) + math.abs(z - s.z)

                -- Over another track's start line: that track is the one being
                -- lapped now, from this line. On a lap only once its first
                -- checkpoint follows (below): a lap whose route crosses that
                -- line meets its own next gate first and goes on (`alt`).
                if moved < 20 then
                    for i, tr in TRACKS do
                        local f = if i ~= (s.track or 0) and #tr.gates > 0 and here(tr.gates[1])
                            then crossed(tr.gates[1], s.x, s.z, x, z) else nil
                        -- Its board and its ghost; a lap only from Space at
                        -- that line (races). A lap going on over another
                        -- track's line stays the lap it is.
                        if f ~= nil and not s.lapping then
                            s.track, s.next, s.alt, s.laps, s.armed = i, 1, nil, 0, false
                            tell_track(p, i, s.name)
                            if s.race == nil then tell(p, "hint") end
                        end
                    end
                end

                local ti    = s.track or 1
                local gates = TRACKS[ti].gates
                local f = if moved < 20 and s.track ~= nil and gates[s.next] ~= nil
                        and here(gates[s.next])
                    then crossed(gates[s.next], s.x, s.z, x, z) else nil
                if f ~= nil then
                    local t = clock - dt + dt * f
                    if s.next == 1 then
                        if s.lapping then
                            local lap  = t - s.started
                            local best = bests[ti][s.name]
                            s.laps += 1
                            lap_done(ti, s.name, lap)
                            if best == nil or lap < best then
                                bests[ti][s.name] = lap
                                best = lap
                                keep_best(ti, s.name)
                                tell_track_riders(ti, board_text(ti))
                            end
                            tell(p, string.format("lap %.3f %.3f", lap, best))
                            if TRACKS[ti].key == "inferno" then engineer_lap(p, s, lap) end
                            if TRACKS[ti].level then level_lap(p, ti, lap) end
                            core.log(string.format("track_game: %s lap %.3f s, best %.3f s%s",
                                                   s.name, lap, best,
                                                   if TRACKS[ti].key == "" then "" else ` ({TRACKS[ti].key})`))
                        elseif s.armed then
                            tell(p, "go")
                        elseif s.race == nil then
                            tell(p, "hint")   -- over its line with no lap begun: Space
                        end
                        if s.lapping or s.armed then
                            s.lapping = true
                            s.started = t
                            rec[s.name] = nil   -- a new lap is recorded from here
                        end
                    elseif s.lapping then
                        -- Only on a lap: through with a race, s.next still
                        -- pointed at its first checkpoint, and the Inferno's
                        -- timed a lap nobody was driving (2026-12-06).
                        tell(p, string.format("cp %d %d %.3f", s.next - 1, #gates - 1,
                                              t - s.started))
                    end
                    if s.lapping then s.next = s.next % #gates + 1 end
                    s.alt = nil
                end

                -- Or the other track's first checkpoint, before this one's
                -- next gate: the other track it is, timed from its line.
                local a = s.alt
                local g2 = a and TRACKS[a.track].gates[2]
                if moved < 20 and a and g2 ~= nil and here(g2) and crossed(g2, s.x, s.z, x, z) ~= nil then
                    local ag = TRACKS[a.track].gates
                    -- What was recorded since that line, timed from it.
                    local r = rec[s.name]
                    if r ~= nil then
                        local off, kept = a.started - s.started, {}
                        for _, smp in r.samples do
                            local t0, rest = string.match(smp, "^(%S+)(.*)$")
                            rest = rest or ""
                            local t = tonumber(t0) or -1
                            if t >= off then
                                table.insert(kept, string.format("%.2f", t - off) .. rest)
                            end
                        end
                        r.track, r.last, r.samples = a.track, r.last - off, kept
                    end
                    s.track, s.started, s.alt, s.laps = a.track, a.started, nil, 0
                    s.next = if #ag >= 3 then 3 else 1
                    tell_track(p, a.track, s.name)
                    tell(p, string.format("run %.3f %d", clock - s.started, 1))
                    core.log(`track_game: {s.name} took the line onto {TRACKS[a.track].key}`)
                end

                -- Off the road -- on a wall, in the grass inside the loop, out
                -- past it -- for OFF_ROAD, and the kart is put back on the
                -- nearest road, standing, facing the way it was going. Only
                -- on a lap: before its start line is crossed a kart goes
                -- where it likes, which is how it reaches pieces somebody
                -- built out in the country, and leaves them again.
                if not s.lapping or over_road(x, y, z) then
                    s.off = 0
                else
                    s.off += dt
                    if s.off >= OFF_ROAD then
                        s.off = 0
                        local rx, rz, ry = road_near(x, y, z)
                        if rx ~= nil and rz ~= nil then
                            local lx, _, lz = core.player_look(p)
                            lx, lz = lx or 0, lz or 0
                            if math.abs(lx) + math.abs(lz) < 0.01 then
                                lx, lz = 0, 1
                            end
                            core.player_place(p, rx, ry or GROUND, rz, lx, 0, lz)
                            core.log(string.format("track_game: %s off the road at %.1f %.1f %.1f, "
                                                   .. "put back at %.1f %.1f", s.name, x, y, z, rx, rz))
                            s.skip = 3   -- and no line is crossed by being put back
                        end
                    end
                end
                -- How fast it goes, smoothed: a claim comes twenty times a
                -- second and a step may see none or two.
                if dt > 0 and moved < 20 then
                    s.vx = s.vx * 0.7 + 0.3 * (x - s.x) / dt
                    s.vz = s.vz * 0.7 + 0.3 * (z - s.z) / dt
                end
                if not INFERNO and TRACKS[ti].key == "" then Sync.wrong.step(p, x, z) end
                s.x, s.y, s.z = x, y, z
                if s.lapping then
                    record(p, s)
                end
            end
            local g = players[p]
            if g ~= nil then
                send_ghost(p, g)
            end

            -- What goes with a kart driven into the other room: its lap.
            local d = players[p]
            if d ~= nil and d.driving then
                -- and what it holds (what:uses,...), or an item was lost crossing
                local held = {}
                for _, it in d.items do table.insert(held, `{it.what}:{it.uses}`) end
                core.player_carry(p, string.format("kart %d %d %d %.3f %s %d %d %d", d.track or 0, d.next,
                                                   if d.lapping then 1 else 0, clock - d.started,
                                                   if #held > 0 then table.concat(held, ",") else "-", d.laps,
                                                   d.race or 0, d.fin or 0))
            elseif d ~= nil and core.player_carried(p) ~= "" and string.sub(core.player_carried(p), 1, 5) == "kart " then
                -- On foot the line goes along too now: not a lap any more.
                core.player_carry(p, "")
            end
        end

        -- And whoever has gone. A player who leaves in a kart leaves it
        -- behind: without this the track loses one every time somebody drives
        -- into the portal home. Not when the kart went too, driven into
        -- another room that takes it (core.body_taken).
        for p, s in players do
            if not present[p] then
                if s.driving and not core.body_taken(p) then
                    park(s.x, s.y, s.z, 0, 1, s.name)
                    core.log(string.format("track_game: %s gone, their kart parked at %.1f %.1f",
                                           s.name, s.x, s.z))
                elseif s.driving then
                    core.log(`track_game: {s.name} drove into another room, and the kart went too`)
                    if s.race ~= nil or s.fin ~= nil then race_away(s) end
                    -- Its part of this lap, kept in case the lap is a record.
                    local r = rec[s.name]
                    if r ~= nil and TRACKS[r.track] ~= nil then
                        r.own = core.shared_storage_get(`ghost@{TRACKS[r.track].key}:{s.name}`)
                    end
                    pending[s.name], rec[s.name] = r, nil
                end
                players[p] = nil
            end
        end
        if INFERNO then relay_step(dt) else race_step(dt) end
        engines_step(dt)
        zaps_step(dt)
        items_step(dt)
        bumps(dt)
        ghosts_step(dt)
    end
end

-- ===================================================== the player's machine

if drawing then
    local total   = -1     -- checkpoints in a lap, once the server has said
    local running = false
    local time    = 0
    local passed  = 0
    local last    = -1
    local best    = -1
    local flash   = ""
    local flash_left = 0
    local count   = -1     -- the countdown's number, -1 when there is none
    local board: { { name: string, t: number } } = {}     -- { name, t } rows, fastest first
    local driving = false  -- in a kart, told by the server
    local looks: { [string]: { number } } = {}   -- the parked karts dressed here, by "x y z"
    local picking = ""     -- the piece on trial while the track editor picks from afar
    -- And the grid of every piece drawn instead of the hotbar meanwhile: the
    -- pieces by their place in track_core's list, the one on trial, those
    -- that fit the open end.
    local pieces: { string } = {}
    local pick_sel = 0
    local pick_fits: { [number]: boolean } = {}
    local GRID_COLS, GRID_SIDE, GRID_GAP = 16, 0.05, 0.006
    -- The middle of square n, x a fraction of the width and y of the height.
    local function grid_at(n: number): (number, number)
        local rows = (#pieces + GRID_COLS - 1) // GRID_COLS
        local col, row = (n - 1) % GRID_COLS, (n - 1) // GRID_COLS
        local step = GRID_SIDE + GRID_GAP
        local aspect = math.max(core.hud.aspect(), 0.1)
        return 0.5 + (col - (GRID_COLS - 1) / 2) * step / aspect,
               1 - 0.02 - GRID_SIDE / 2 - (rows - 1 - row) * step
    end
    -- The square under the cursor, or 0.
    local function grid_under(): number
        local mx, my = core.hud.mouse()
        if mx == nil then
            return 0
        end
        local aspect = math.max(core.hud.aspect(), 0.1)
        for n = 1, #pieces do
            local x, y = grid_at(n)
            if math.abs(mx - x) * aspect <= GRID_SIDE / 2 and math.abs(my :: number - y) <= GRID_SIDE / 2 then
                return n
            end
        end
        return 0
    end

    -- The power-up held (server's "item"), and what is on this kart or on
    -- this screen ("fx"), counted down here.
    type Slot = { what: string, uses: number, rolling: number }
    local slots: { Slot } = {}       -- { what, uses, rolling }, the one used next first
    local fx: { [string]: number } = { boost = 0, star = 0, spin = 0, slow = 0, ink = 0, bolt = 0, bullet = 0 }
    local booms: { { number } } = {}   -- the blue shell's bursts: x y z and how long ago
    local own_was, own_dir = { 0, 0 }, { 0, -1 }   -- this kart's last place and way, for its bullet's flames
    local blots: { { x: number, y: number, s: number } } = {}       -- the ink: { x, y, s } on the screen
    local back_held = false
    local NAMES: { [string]: string } = { boost = "BOOST", boost3 = "TRIPLE BOOST", banana = "BANANA", shell = "SHELL",
                    homing = "HOMING SHELL", ink = "INK", star = "STAR", bolt = "LIGHTNING", blue = "BLUE SHELL",
                    bullet = "BULLET" }
    local COLOURS: { [string]: { number } } = { boost = { 255, 120, 60 }, boost3 = { 255, 120, 60 }, banana = { 250, 215, 50 },
                      shell = { 60, 200, 80 }, homing = { 230, 50, 40 }, ink = { 120, 110, 200 },
                      star = { 255, 230, 80 }, bolt = { 120, 200, 255 }, blue = { 60, 120, 255 },
                      bullet = { 200, 200, 210 } }
    local ORDER = { "boost", "banana", "shell", "homing", "ink", "star", "bolt", "boost3", "blue", "bullet" }

    -- The place in the race (the server's "pos"), 0 for none, of how many.
    local place, of = 0, 0
    local race_lap, race_laps = 0, 0   -- in a race (races): its lap and how many, 0 0 for none
    -- Finished a race: its place and time, shown big for a while; and the
    -- race's board once it is over (the server's "finish" and "results").
    local finished_place, finished_time, finished_left = 0, 0, 0
    local results: { { string } } = {}
    local results_left = 0
    local podium_on = false   -- the camera on the podium: the board out of its way
    -- The minimap in a race (the server's "mm"): the track's line as points
    -- every 2 m and its bounds, by track; who is where; how long that holds.
    -- (And when this player got into a kart: the start line's hint is shown
    -- for a while after, and then only near a start line.)
    local mm = { ti = 0, dots = {} :: { { number } }, left = 0, got_in = -100,
                 shapes = {} :: { [number]: { pts: { number }, x0: number, z0: number, span: number, w: number, h: number } } }
    -- The karts the lightning struck (the server's zaps): where, how long ago.
    local zaps: { { number } } = {}
    local zaps_at = 0
    local ZAP_FOR = 4   -- the server's SLOW: how long the static stays
    -- The ghost of the track being lapped (the server's "ghost" and "gh"):
    -- its places, { t, x, y, z, yaw } by the time into its lap, how much
    -- faster than they were driven it plays them, its colours, and how far
    -- into its lap it is -- started with this kart's lap.
    type Mark = { t: number, x: number, y: number, z: number, yaw: number, pitch: number, roll: number }
    local ghost: { Mark } = {}
    local ghost_name, ghost_pace, ghost_tint, ghost_t = "", 1, 0, 0
    local GHOST_ALPHA = 0.35

    local function clock_text(t: number): string
        return string.format("%d:%05.2f", t // 60, t % 60)
    end

    heard = function(text: string)
        local w = string.split(text, " ")
        if w[1] == "pick" and w[2] == "list" then
            -- "pick list <first> name,name,..."
            local first = tonumber(w[3]) or 1
            for k, name in string.split(w[4] or "", ",") do
                pieces[first + k - 1] = name
            end
        elseif w[1] == "pick" then
            -- "pick off", or "pick x y z distance yaw pitch|label|on trial|fits"
            local parts = string.split(string.sub(text, 6), "|")
            if #parts < 2 then
                picking = ""
                core.fixed_view(0, 0, 0, 0, 0, 50, 0, 0.6)
                core.engine_hud(true)
            else
                picking = parts[2]
                pick_sel = tonumber(parts[3]) or 0
                pick_fits = {}
                for _, n in string.split(parts[4] or "", ",") do
                    if tonumber(n) then pick_fits[tonumber(n) :: number] = true end
                end
                core.engine_hud(false)
                local n = string.split(parts[1], " ")
                core.fixed_view(tonumber(n[1]) or 0, tonumber(n[2]) or 0, tonumber(n[3]) or 0,
                    tonumber(n[4]) or 1, tonumber(n[5]) or 0, tonumber(n[6]) or 50, 0, 0.6)
            end
        elseif w[1] == "ready" then
            total, running, passed = tonumber(w[2]) or -1, false, 0
        elseif w[1] == "count" then
            count = tonumber(w[2]) or -1
            if count == 0 then
                flash, flash_left, count = "GO", 1.0, -1
            end
        elseif w[1] == "best" then
            best = tonumber(w[2]) or best
        elseif w[1] == "board" then
            board = {}
            for i = 2, #w - 1, 2 do
                table.insert(board, { name = w[i], t = tonumber(w[i + 1]) or 0 })
            end
        elseif w[1] == "go" then
            running, time, passed, ghost_t = true, 0, 0, 0
        elseif w[1] == "run" then
            -- A lap driven in from the other room, so far.
            running, time, passed = true, tonumber(w[2]) or 0, tonumber(w[3]) or 0
            ghost_t = time * ghost_pace
        elseif w[1] == "cp" then
            passed = tonumber(w[2]) or passed
            flash = `CHECKPOINT {w[2]}   {clock_text(tonumber(w[4]) or 0)}`
            flash_left = 1.5
        elseif w[1] == "kart" then
            -- In a kart or out of one: a kart is driven from behind it, and a
            -- body on foot is looked out of.
            -- Only when it changes: "kart 0" to a body already on foot
            -- (walked back in) leaves the view the player chose.
            local now = w[2] == "1"
            if now == driving then return end
            driving = now
            if driving then mm.got_in = clock end
            core.view(if driving then 5 else 0)
            -- What this machine draws its own body as: the server dresses
            -- everybody else, and its welcome carries one model, the robot.
            core.body_model(0, if driving then core.model_id("track_core:kart") else 0)
            if not driving then
                running, count = false, -1
                slots = {}
                place, of = 0, 0
            end
        elseif w[1] == "dress" then
            -- The kart this machine draws its own body in (the server's
            -- dress_kart): the parts in slots 1..5, the kart itself, painted, in 6.
            local tint = tonumber(w[2]) or 0
            for i = 1, 6 do
                local m = tonumber(w[2 + i]) or 0
                core.player_wear(1, i, m, if m ~= 0 then tint else 0)   -- this machine's own, as core.players() has it
            end
        elseif w[1] == "look" then
            -- A parked kart as its last driver had it ("look x y z tint
            -- pieces..."), or "look reset" before every one of them again.
            if w[2] == "reset" then
                for _, c in looks do
                    core.cell_look(c[1], c[2], c[3], 0, "")
                end
                looks = {}
            else
                local x, y, z = tonumber(w[2]) or 0, tonumber(w[3]) or 0, tonumber(w[4]) or 0
                local tint = tonumber(w[5]) or 0
                local key = `{x} {y} {z}`
                core.cell_look(x, y, z, tint, table.concat(w, " ", 6))
                looks[key] = if tint ~= 0 or #w > 5 then { x, y, z } else nil
            end
        elseif w[1] == "items" then
            slots = {}
            for i = 2, #w do
                local f = string.split(w[i], ":")
                table.insert(slots, { what = f[1], uses = tonumber(f[2]) or 1, rolling = tonumber(f[3]) or 0 })
            end
        elseif w[1] == "fx" then
            local t = tonumber(w[3]) or 0
            if w[2] == "clear" then
                for k in fx do fx[k] = 0 end
            elseif w[2] == "ink" then
                fx.ink = t
                blots = {}
                for _ = 1, 9 do
                    table.insert(blots, { x = 0.15 + math.random() * 0.7, y = 0.2 + math.random() * 0.6,
                                          s = 0.25 + math.random() * 0.3 })
                end
            elseif w[2] == "boltgo" or w[2] == "inkgo" then
                fx.bolt = if w[2] == "boltgo" then 0.3 else 0
                flash, flash_left = `{if w[2] == "boltgo" then "LIGHTNING" else "INK"} FROM {w[3] or ""}`, 1.5
            elseif fx[w[2]] ~= nil then
                fx[w[2]] = t
                if w[2] == "bullet" then
                    -- This machine draws its own body: a bullet, or the kart again.
                    core.body_model(0, core.model_id(if t > 0 then "track_core:bullet" else "track_core:kart"))
                end
                if w[2] == "spin" then
                    flash, flash_left = "SPIN!", 1.0
                elseif w[2] == "boost" then
                    flash, flash_left = "BOOST", 0.6
                elseif w[2] == "star" then
                    flash, flash_left = "STAR", 1.0
                end
            end
        elseif w[1] == "pos" then
            place, of = tonumber(w[2]) or 0, tonumber(w[3]) or 0
        elseif w[1] == "racelap" then
            race_lap, race_laps = tonumber(w[2]) or 0, tonumber(w[3]) or 0
        elseif w[1] == "boom" then
            table.insert(booms, { tonumber(w[2]) or 0, tonumber(w[3]) or 0, tonumber(w[4]) or 0, 0 })
        elseif w[1] == "zaps" then
            zaps, zaps_at = {}, 0
            for part in string.gmatch(string.sub(text, 6), "[^;]+") do
                local v = string.split(part, " ")
                table.insert(zaps, { tonumber(v[1]) or 0, tonumber(v[2]) or 0, tonumber(v[3]) or 0, tonumber(v[4]) or 0 })
            end
        elseif w[1] == "finish" then
            finished_place, finished_time, finished_left = tonumber(w[2]) or 0, tonumber(w[3]) or 0, 6
            running, race_lap, race_laps = false, 0, 0
        elseif w[1] == "results" then
            results, results_left = {}, 10
            for part in string.gmatch(string.sub(text, 9), "[^;]+") do
                table.insert(results, string.split(part, " "))
            end
        elseif w[1] == "mm" then
            mm.ti, mm.dots, mm.left = tonumber(w[2]) or 0, {}, 1.0
            for _, d in string.split(w[3] or "", ";") do
                local f = string.split(d, ",")
                if #f == 3 then
                    table.insert(mm.dots, { tonumber(f[1]) or 0, tonumber(f[2]) or 0, tonumber(f[3]) or 1 })
                end
            end
        elseif w[1] == "podium" then
            -- "podium x y z yaw": the camera on the podium from the road, a
            -- little above it; "podium off" back to the eye.
            podium_on = w[2] ~= "off"
            if not podium_on then
                core.fixed_view(0, 0, 0, 0, 0, 50, 0, 0.8)
            else
                core.fixed_view(tonumber(w[2]) or 0, tonumber(w[3]) or 0, tonumber(w[4]) or 0,
                    12, tonumber(w[5]) or 0, 38, 0, 1.2)
            end
        elseif w[1] == "hint" then
            flash, flash_left = "PRESS {key:space}: ON YOUR OWN OR A RACE", 2.5
        elseif w[1] == "lapstop" then
            running, race_lap, race_laps, place, of = false, 0, 0, 0, 0
        elseif w[1] == "ghost" then
            ghost = {}
            ghost_name = if w[2] == "off" then "" else w[2]
            ghost_pace = math.max(tonumber(w[4]) or 1, 0.1)
            ghost_tint = tonumber(w[5]) or 0
        elseif w[1] == "gh" then
            for _, m in string.split(string.sub(text, 4), ";") do
                local f = string.split(m, " ")
                if #f >= 5 then
                    table.insert(ghost, { t = tonumber(f[1]) or 0, x = tonumber(f[2]) or 0,
                                          y = tonumber(f[3]) or 0, z = tonumber(f[4]) or 0,
                                          yaw = tonumber(f[5]) or 0,
                                          -- a ghost kept before 2026-11-28 has no tilt: flat
                                          pitch = tonumber(f[6]) or 0, roll = tonumber(f[7]) or 0 })
                end
            end
        elseif w[1] == "lap" then
            last, best = tonumber(w[2]) or 0, tonumber(w[3]) or 0
            ghost_t = 0
            running, time, passed = true, 0, 0
            flash = `LAP {clock_text(last)}`
            flash_left = 2.5
        end
    end

    if not serving then
        core.event.on("core:net_message", function(ev)
            heard(ev.text :: string)
        end)
    end

    -- Getting out is F -- a key a driver presses meaning to, where a right
    -- click got them out by mistake; the engine's own F (fly) does nothing to a
    -- body that drives. A right click while driving is claimed and does
    -- nothing, so it does not build or open something either. Getting IN is an
    -- ordinary right click on the parked kart, which the engine carries to the
    -- server as core:used.
    -- The track editor picking from afar: B in and out, A and D the piece on
    -- trial, a left click on the grid puts that one on trial instead (and
    -- nothing anywhere else: a click that kept whatever was on trial put
    -- pieces down nobody wanted), W keeps it, S takes the last back, F closes
    -- the circuit.
    local PICK_KEYS: { [string]: string } = { key_a = "prev", key_d = "next", key_w = "put", key_s = "undo", key_f = "close" }
    local function pick(player: number, what: string)
        if serving then
            pcall(core.event.emit, "track_core:pick", { player = player, what = what })
        else
            core.net.send(0, `pick {what}`)
        end
    end

    core.event.on("core:input", function(ev)
        if ev.action == "key_b" and (picking ~= "" or core.held_item(1) == "track_core:editor") then
            pick(ev.player, "toggle")
        elseif picking ~= "" and (PICK_KEYS[ev.action] ~= nil or ev.action == "mouse_right"
                                  or ev.action == "mouse_left") then
            ev.cancel = true
            if PICK_KEYS[ev.action] then
                pick(ev.player, PICK_KEYS[ev.action])
            elseif ev.action == "mouse_left" then
                local n = grid_under()
                if n > 0 then
                    pick(ev.player, `sel {n}`)
                end
            end
        elseif ev.action == "mouse_right" and driving then
            ev.cancel = true
        elseif ev.action == "key_f" and driving then
            ev.cancel = true
            if serving then
                get_out(ev.player :: number)
            else
                core.net.send(0, "off")
            end
        elseif ev.action == "mouse_left" and driving then
            -- The power-up, once the roulette has stopped; S held throws it
            -- behind. Claimed whatever: a kart does not dig.
            ev.cancel = true
            if slots[1] ~= nil and slots[1].rolling <= 0 then
                if serving then
                    use_item(ev.player :: number, back_held)
                else
                    core.net.send(0, if back_held then "use back" else "use")
                end
            end
        elseif ev.action == "key_s" or ev.action == "key_s_up" then
            back_held = ev.action == "key_s"
        elseif ev.action == "key_r" and driving then
            ev.cancel = true
            if serving then
                respawn(ev.player :: number)
            else
                core.net.send(0, "respawn")
            end
        elseif ev.action == "key_space" and driving then
            -- At a start line, the server opens the menu of how to lap
            -- (races), and the key is not a hop; anywhere else it is one.
            -- The server knows every start line, a player's own tracks too;
            -- this machine the game's, which it takes the key from.
            local x, _, z = core.player_pos(ev.player :: number)
            -- Not in a race (race_laps, from the server's racelap): there it
            -- is a hop, as the server reads it, and taken here it never was.
            if x ~= nil and race_laps == 0 and start_line_at(x, z :: number) ~= nil then ev.cancel = true end
            if serving then
                at_line(ev.player :: number)
            else
                core.net.send(0, "line")
            end
        end
    end)

    -- Below the engine's debug lines, which own the top left.
    core.hud.pass("track_game:hud", 100, function()
        if picking ~= "" then
            core.hud.text(0.5, 0.12, picking, 0.035, 1, 255, 255, 255, 255)
            core.hud.text(0.5, 0.17,
                "CLICK A PIECE  TRY IT    {key:w}  KEEP IT    {key:a} / {key:d}  ANOTHER ONE THAT FITS    {key:s}  UNDO    {key:f}  CLOSE CIRCUIT    {key:b}  BACK",
                0.018, 1, 200, 200, 200, 255)
            -- The grid: what fits the open end lit, the rest dimmed, the one
            -- on trial framed in yellow, the one under the cursor named.
            local under = grid_under()
            local aspect = math.max(core.hud.aspect(), 0.1)
            local rows = (#pieces + GRID_COLS - 1) // GRID_COLS
            local step = GRID_SIDE + GRID_GAP
            local _, top = grid_at(1)
            core.hud.rect(0.5, top - GRID_SIDE / 2 + rows * step / 2,
                GRID_COLS * step + GRID_GAP, rows * step + GRID_GAP, 15, 15, 18, 190)
            for n, name in pieces do
                local x, y = grid_at(n)
                core.hud.item(`track_core:{name}`, x, y, GRID_SIDE)
                if not pick_fits[n] then
                    core.hud.rect(x, y, GRID_SIDE, GRID_SIDE, 0, 0, 0, 170)
                end
                if n == pick_sel or n == under then
                    local c = if n == pick_sel then { 255, 220, 80 } else { 255, 255, 255 }
                    local t, half = 0.004, GRID_SIDE / 2
                    core.hud.rect(x, y - half, GRID_SIDE, t, c[1], c[2], c[3], 255)
                    core.hud.rect(x, y + half, GRID_SIDE, t, c[1], c[2], c[3], 255)
                    core.hud.rect(x - half / aspect, y, t, GRID_SIDE, c[1], c[2], c[3], 255)
                    core.hud.rect(x + half / aspect, y, t, GRID_SIDE, c[1], c[2], c[3], 255)
                end
            end
            if under > 0 then
                local _, y = grid_at(1)
                core.hud.text(0.5, y - GRID_SIDE, `{pieces[under]}{if pick_fits[under] then "" else "  (does not fit here)"}`,
                    0.025, 1, 255, 255, 255, 255)
            end
        end
        if total < 0 then
            return
        end
        -- The place in the race, when there is somebody to race.
        if core.hud.zoom then core.hud.zoom(0.03, 0.22, core.hud.scale()) end
        if of >= 2 and place > 0 then
            local th = if place == 1 then "ST" elseif place == 2 then "ND" elseif place == 3 then "RD" else "TH"
            core.hud.text(0.03, 0.22, `{place}{th}`, 0.08, 0, 255, 255, 255, 255)
            core.hud.text(0.03, 0.29, `OF {of}`, 0.03, 0, 200, 200, 200, 255)
        end
        if race_laps > 0 and race_lap > 0 then
            core.hud.text(0.03, 0.34, `LAP {race_lap}/{race_laps}`, 0.035, 0, 255, 210, 80, 255)
        end
        if core.hud.zoom then core.hud.zoom(0.97, 0.17, core.hud.scale()) end
        if ghost_name ~= "" and #ghost > 0 and running then
            core.hud.text(0.97, 0.17, `GHOST  {string.upper(ghost_name)}`, 0.022, 2, 170, 210, 255, 255)
        end
        if core.hud.zoom then core.hud.zoom(0.5, 0.22, core.hud.scale()) end
        if count > 0 then
            core.hud.text(0.5, 0.3, `{count}`, 0.12, 1, 255, 210, 80, 255)
        elseif running then
            core.hud.text(0.5, 0.22, clock_text(time), 0.06, 1, 255, 255, 255, 255)
            core.hud.text(0.5, 0.28, `CHECKPOINT {passed} / {total}`, 0.03, 1, 220, 220, 220, 255)
            core.hud.text(0.5, 0.32, "{key:ctrl}  DRIFT    {key:r}  BACK TO THE LAST CHECKPOINT    {key:f}  GET OUT", 0.018, 1, 180, 180, 180, 255)
        elseif not driving then
            if picking == "" and not podium_on then
                core.hud.text(0.5, 0.22, "RIGHT CLICK A KART TO GET IN", 0.04, 1, 255, 255, 255, 255)
            end
        elseif race_laps == 0 and finished_left <= 0 then   -- in a race before its line, or just in: nothing to press
            -- Said for 8 s after getting in, then only within 30 of a
            -- start line: everywhere, it was over the paddock and the fast
            -- food's lane for good (2026-12-01).
            local near = clock - mm.got_in < 8
            local px, _, pz = core.player_pos(1)
            if not near and px ~= nil and pz ~= nil then
                for _, tr in TRACKS do
                    local g = tr.gates[1]
                    if g ~= nil then
                        local mid = (g.from + g.to) / 2
                        local gx, gz = if g.axis == "x" then g.at else mid, if g.axis == "x" then mid else g.at
                        if (px - gx) ^ 2 + (pz - gz) ^ 2 < 900 then near = true break end
                    end
                end
            end
            if near then
                core.hud.text(0.5, 0.22, "AT A START LINE PRESS {key:space}", 0.04, 1, 255, 255, 255, 255)
                core.hud.text(0.5, 0.27, "{key:ctrl}  DRIFT    {key:f}  GET OUT", 0.018, 1, 180, 180, 180, 255)
            end
        end
        if core.hud.zoom then core.hud.zoom(0.97, 0.22, core.hud.scale()) end
        if last >= 0 then
            core.hud.text(0.97, 0.22, `LAST {clock_text(last)}`, 0.03, 2, 220, 220, 220, 255)
        end
        if best >= 0 then
            core.hud.text(0.97, 0.27, `BEST {clock_text(best)}`, 0.03, 2, 255, 210, 80, 255)
        end
        if #board > 0 then
            core.hud.text(0.97, 0.36, "FASTEST", 0.025, 2, 200, 200, 200, 255)
            for i, row in board do
                core.hud.text(0.97, 0.36 + 0.04 * i, `{row.name}  {clock_text(row.t)}`, 0.025, 2,
                              235, 235, 235, 255)
            end
        end
        if core.hud.zoom then core.hud.zoom(0.5, 0.4, core.hud.scale()) end
        if flash_left > 0 and finished_left <= 0 then
            core.hud.text(0.5, 0.4, flash, 0.045, 1, 255, 210, 80,
                          math.floor(255 * math.min(1, flash_left * 2)))
        end
        -- Over the line for the last time: FINISH, the place and the time.
        if core.hud.zoom then core.hud.zoom(0.5, 0.2, core.hud.scale()) end
        if finished_left > 0 then
            local a = math.floor(255 * math.min(1, finished_left))
            local k = finished_place
            local th = if k == 1 then "ST" elseif k == 2 then "ND" elseif k == 3 then "RD" else "TH"
            core.hud.text(0.5, 0.2, "FINISH", 0.09, 1, 255, 255, 255, a)
            core.hud.text(0.5, 0.31, `{k}{th}   {clock_text(finished_time)}`, 0.05, 1, 255, 210, 80, a)
        end
        -- The minimap, right of the screen: the track's line, the others
        -- (bots orange, players blue) and this kart white and bigger.
        if core.hud.zoom then core.hud.zoom() end
        if mm.left > 0 and race_laps > 0 and TRACKS[mm.ti] ~= nil and TRACKS[mm.ti].line ~= nil then
            local shape = mm.shapes[mm.ti]
            if shape == nil then
                local corners: { { number } } = {}
                for _, c in string.split(TRACKS[mm.ti].line :: string, ";") do
                    local f = string.split(string.gsub(c, "!", ""), ",")
                    table.insert(corners, { tonumber(f[1]) or 0, tonumber(f[2]) or 0 })
                end
                local pts: { number } = {}
                local x0: number, z0: number, x1: number, z1: number = math.huge, math.huge, -math.huge, -math.huge
                for i, a in corners do
                    local b = corners[i % #corners + 1]
                    local n = math.max(1, math.floor(math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2) / 2))
                    for k = 0, n - 1 do
                        local x: number = a[1] + (b[1] - a[1]) * k / n
                        local z: number = a[2] + (b[2] - a[2]) * k / n
                        table.insert(pts, x)
                        table.insert(pts, z)
                        x0, z0, x1, z1 = math.min(x0, x), math.min(z0, z), math.max(x1, x), math.max(z1, z)
                    end
                end
                shape = { pts = pts, x0 = (x0 + x1) / 2, z0 = (z0 + z1) / 2, span = math.max(x1 - x0, z1 - z0, 1),
                          w = x1 - x0, h = z1 - z0 }
                mm.shapes[mm.ti] = shape
            end
            local sp = shape :: { pts: { number }, x0: number, z0: number, span: number, w: number, h: number }
            local aspect = math.max(core.hud.aspect(), 0.1)
            local side = 0.26                          -- of the screen's height; x a fraction of its width, sizes of its height
            local cx, cy = 1 - (side / 2 + 0.03) / aspect, 0.6
            local k = side * 0.9 / sp.span
            local function at(x: number, z: number): (number, number)
                return cx + (x - sp.x0) * k / aspect, cy + (z - sp.z0) * k
            end
            core.hud.rect(cx, cy, sp.w * k + 0.03, sp.h * k + 0.03, 10, 12, 20, 170)
            for i = 1, #sp.pts, 2 do
                local x, y = at(sp.pts[i], sp.pts[i + 1])
                core.hud.rect(x, y, 0.007, 0.007, 200, 200, 210, 220)
            end
            local me = nil
            for _, d in mm.dots do
                if d[3] == 0 then me = d continue end
                local x, y = at(d[1], d[2])
                if d[3] == 1 then
                    core.hud.rect(x, y, 0.016, 0.016, 255, 140, 30, 255)
                else
                    core.hud.rect(x, y, 0.016, 0.016, 70, 170, 255, 255)
                end
            end
            local px, _, pz = core.player_pos(1)
            if px ~= nil and pz ~= nil then
                local x, y = at(px, pz)
                core.hud.rect(x, y, 0.024, 0.024, 0, 0, 0, 255)
                core.hud.rect(x, y, 0.017, 0.017, 255, 255, 255, 255)
            elseif me ~= nil then
                local x, y = at(me[1], me[2])
                core.hud.rect(x, y, 0.017, 0.017, 255, 255, 255, 255)
            end
        end

        -- The race's board, once everybody is in.
        if results_left > 0 and #results > 0 then
            local a = math.floor(255 * math.min(1, results_left))
            local top = if podium_on then 0.5 else 0.42
            local cx = if podium_on then 0.83 else 0.5
            if core.hud.zoom then core.hud.zoom(cx, top, core.hud.scale()) end
            core.hud.rect(cx, top + 0.02 + 0.022 * #results, if podium_on then 0.3 else 0.42, 0.09 + 0.045 * #results, 10, 10, 20,
                          math.floor(170 * math.min(1, results_left)))
            core.hud.text(cx, top - 0.005, "RESULTS", 0.035, 1, 255, 210, 80, a)
            for i, row in results do
                local t = row[3] or ""
                local shown = if string.sub(t, 1, 1) == "-" then `LAP {string.sub(t, 2)}` else clock_text(tonumber(t) or 0)
                core.hud.text(cx, top + 0.045 * i + 0.01, `{row[1]}.  {row[2]}   {shown}`, 0.028, 1, 235, 235, 235, a)
            end
        end

        -- The power-ups: two slots on the left, the one used next below and
        -- bigger, the roulette turning in a slot for a second after a box.
        if driving then
            local function slot(y: number, size: number, it: Slot?): string?
                core.hud.rect(0.08, y, size, size, 20, 20, 30, 170)
                core.hud.rect(0.08, y, size * 0.88, size * 0.88, 50, 50, 70, 200)
                if it == nil then
                    return nil
                end
                local shown = it.what
                if it.rolling > 0 then
                    shown = ORDER[math.floor(it.rolling * 14) % #ORDER + 1]
                end
                local icon = if shown == "boost3" then "boost" else shown
                core.hud.image(`track_core_item_{icon}.png`, 0.08, y, size * 0.77, size * 0.77, 255)
                return shown
            end
            if core.hud.zoom then core.hud.zoom(0.08, 0.5, core.hud.scale()) end
            slot(0.385, 0.08, slots[2])
            local first = slots[1]
            local shown = slot(0.5, 0.13, first)
            if shown ~= nil then
                local c = COLOURS[shown]
                local label = NAMES[shown]
                if first.rolling <= 0 and first.uses > 1 then
                    label = `{label}  x{first.uses}`
                end
                core.hud.text(0.08, 0.59, label, 0.022, 1, c[1], c[2], c[3], 255)
                if first.rolling <= 0 then
                    core.hud.text(0.08, 0.62, "LEFT CLICK  (S: BEHIND)", 0.015, 1, 190, 190, 190, 255)
                end
            else
                core.hud.text(0.08, 0.59, "NO ITEM", 0.018, 1, 150, 150, 150, 255)
            end
        end

        if core.hud.zoom then core.hud.zoom() end
        -- A star: the edges of the screen in turning colours.
        if fx.star > 0 then
            local h = (clock * 4) % 3
            local r = math.floor(255 * math.clamp(math.abs(h - 1.5) - 0.5, 0, 1))
            local g = math.floor(255 * math.clamp(1 - math.abs(h - 1), 0, 1))
            local b = math.floor(255 * math.clamp(1 - math.abs(h - 2), 0, 1))
            core.hud.rect(0.5, 0.01, 4, 0.02, r, g, b, 200)
            core.hud.rect(0.5, 0.99, 4, 0.02, r, g, b, 200)
            core.hud.rect(0.0, 0.5, 0.04, 1, r, g, b, 200)
            core.hud.rect(1.0, 0.5, 0.04, 1, r, g, b, 200)
        end
        if fx.boost > 0 then
            core.hud.rect(0.5, 0.5, 4, 1, 255, 140, 40, math.floor(50 * fx.boost))
        end
        if fx.slow > 0 then
            core.hud.text(0.5, 0.46, "SLOWED", 0.03, 1, 120, 200, 255, 220)
        end
        if fx.bolt > 0 then
            core.hud.rect(0.5, 0.5, 4, 1, 255, 255, 255, math.floor(600 * fx.bolt))
        end
        -- Ink: blots over the middle, gone in the last second.
        if fx.ink > 0 then
            local a = math.floor(235 * math.min(1, fx.ink))
            for _, b in blots do
                core.hud.image("track_core_ink_blot.png", b.x, b.y, b.s, b.s, a)
            end
        end
    end)

    -- The ghost: where its lap had it this far in, between the two places
    -- recorded either side, as the kart model seen through.
    local function ghost_at(t: number): Mark?
        local n = #ghost
        if n < 2 or t < ghost[1].t or t > ghost[n].t then
            return nil
        end
        local lo, hi = 1, n
        while hi - lo > 1 do
            local mid = (lo + hi) // 2
            if ghost[mid].t <= t then lo = mid else hi = mid end
        end
        local a, b = ghost[lo], ghost[hi]
        local f = if b.t > a.t then (t - a.t) / (b.t - a.t) else 0
        local function between(u: number, v: number): number
            return u + ((v - u + math.pi) % (2 * math.pi) - math.pi) * f
        end
        return { t = t, x = a.x + (b.x - a.x) * f, y = a.y + (b.y - a.y) * f, z = a.z + (b.z - a.z) * f,
                 yaw = between(a.yaw, b.yaw), pitch = between(a.pitch, b.pitch), roll = between(a.roll, b.roll) }
    end
    core.render.pass("track_game:ghost", 100, function()
        if not running or not driving or ghost_name == "" then
            return
        end
        local m = ghost_at(ghost_t)
        local kart = core.model_id("track_core:kart")
        if m ~= nil and kart ~= 0 then
            -- The recorded yaw is atan2 of the look (0 facing +z); the kart's
            -- nose is -z, so half a turn more. The driver sits in it as on a
            -- real kart: the robot's drive_idle is authored about the kart's
            -- origin (the client's rider).
            local yaw = m.yaw + math.pi
            -- Tipped as the client tips a chassis (body_place): the nose up
            -- by pitch, the right side down by roll.
            core.render.model(kart, m.x, m.y, m.z, yaw, 1, m.pitch, -m.roll, 0, GHOST_ALPHA, ghost_tint)
            local robot = core.model_id("track_core:robot")
            if robot == 0 then robot = core.model_id("robot:robot") end   -- the Inferno's
            if robot ~= 0 then
                core.render.model(robot, m.x, m.y, m.z, yaw, 1, m.pitch, -m.roll, 0, GHOST_ALPHA, 0, "drive_idle",
                    ghost_t)
            end
        end
    end)

    -- The lightning: a bolt out of the sky onto each kart it struck, then the
    -- static left on it while it is slow -- sparks, and little arcs jumping
    -- about the bodywork (the engine's "bolt" and "sparks" effects).
    core.render.pass("track_game:zaps", 110, function()
        -- This machine's own kart where it is drawn, not where the server last
        -- had it: the static hung a little beside a kart going fast.
        local ox, oy, oz = core.player_pos(1)
        for i, z in zaps do
            local x, y, zz = z[1], z[2], z[3]
            if ox ~= nil and (x - ox) ^ 2 + (zz - oz) ^ 2 < 16 then x, y, zz = ox, oy, oz end
            local age = z[4] + zaps_at
            if age < 0.45 then
                core.render.fx("bolt", x, y + 45, zz, 0.7, 200, 215, 255, 255, age / 0.45, x, y + 0.6, zz)
                core.render.fx("glow", x, y + 0.8, zz, 2.5, 190, 210, 255, 220, age / 0.45)
            else
                local fade = 1 - 0.5 * math.clamp((age - 0.45) / (ZAP_FOR - 0.45), 0, 1)
                local pulse = 0.5 + 0.5 * math.sin(age * 23 + i)
                core.render.fx("glow", x, y + 0.7, zz, 1.1 + 0.3 * pulse, 120, 160, 255, math.floor(150 * fade), 0.5)
                core.render.fx("sparks", x, y + 0.7, zz, 1.3, 170, 200, 255, math.floor(255 * fade), (zaps_at * 3 + i * 0.37) % 1)
                -- Four arcs a frame over the bodywork, jumping to a new place
                -- eight times a second.
                local k = math.floor((age + i) * 8)
                for a = 1, 4 do
                    local r1, r2 = (k * 7 + a * 13) % 17 / 17, (k * 11 + a * 5) % 13 / 13
                    local ax, az = math.cos(r1 * 6.283) * 1.0, math.sin(r1 * 6.283) * 1.0
                    local bx, bz = math.cos(r2 * 6.283) * 0.8, math.sin(r2 * 6.283) * 0.8
                    core.render.fx("bolt", x + ax, y + 0.2 + r2 * 0.6, zz + az, 0.14, 190, 215, 255, math.floor(255 * fade),
                                   (age * 8) % 1, x + bx, y + 1.0 + r1 * 0.6, zz + bz)
                end
            end
        end
    end)

    -- The blue shell bursting: a shock wave over the road and a flash; and a
    -- bullet's flames, out of the back of this machine's own kart.
    core.render.pass("track_game:blasts", 111, function()
        for _, b in booms do
            local u = b[4] / 0.8
            core.render.fx("ring", b[1], b[2] + 0.1, b[3], 1 + 4.5 * u, 90, 150, 255, 255, u)
            core.render.fx("glow", b[1], b[2] + 1, b[3], 4 * (1 - u) + 0.5, 140, 190, 255, math.floor(255 * (1 - u)), u)
        end
        local x, y, z = core.player_pos(1)
        -- Which way it goes, from where it was drawn last: the look on this
        -- machine is the camera's.
        if x ~= nil then
            local mx, mz = x - own_was[1], z - own_was[2]
            if mx * mx + mz * mz > 0.01 then own_dir[1], own_dir[2] = mx, mz end
            own_was[1], own_was[2] = x, z
        end
        if fx.bullet > 0 and driving then
            local lx, lz = own_dir[1], own_dir[2]
            if x ~= nil then
                local n = math.max(math.sqrt(lx * lx + lz * lz), 1e-3)
                local fx2, fz2 = lx / n, lz / n
                core.render.fx("jet", x - fx2 * 1.2, y + 0.6, z - fz2 * 1.2, 0.6, 255, 170, 60, 255, (zaps_at * 4) % 1,
                               x - fx2 * 4.5, y + 0.6, z - fz2 * 4.5)
                core.render.fx("streak", x - fx2 * 6, y + 1.0, z - fz2 * 6, 0.5, 230, 230, 255, 160, (zaps_at * 2) % 1,
                               x, y + 1.0, z)
            end
        end
    end)

    function client_step(dt: number)
        zaps_at += dt
        for i = #booms, 1, -1 do
            booms[i][4] += dt
            if booms[i][4] > 0.8 then table.remove(booms, i) end
        end
        if running then
            time += dt
            ghost_t += dt * ghost_pace
        end
        finished_left = math.max(0, finished_left - dt)
        results_left = math.max(0, results_left - dt)
        mm.left = math.max(0, mm.left - dt)
        if flash_left > 0 then
            flash_left -= dt
        end
        for _, it in slots do
            it.rolling = math.max(0, it.rolling - dt)
        end
        for k, t in fx do
            fx[k] = math.max(0, t - dt)
        end
    end
end

function on_step(dt: number)
    clock += dt
    if serving then
        server_step(dt)
    end
    if drawing then
        client_step(dt)
    end
end
