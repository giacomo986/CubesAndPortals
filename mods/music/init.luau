--!strict
-- music: a short tune going round each player (core.sound_loop), chosen by the
-- land they stand on (core.biome) and moved with them every tick, as the
-- weather's rain is. Four tunes, made by tools/make_loop_sounds.py: the
-- plains, the desert, the cold (tundra and peaks) and the water's edge.
-- Nothing underground, where the caves have their own sounds (lava), and
-- nothing in a world with no generator to say what land it is.
--
-- Loops of one name are one voice as loud as the nearest, so two players on
-- the plains together hear one tune, not two out of step.
--
-- music:quiet: a mod with music of its own where it is (the ogre's dances,
-- a hall's band) says so every second or so, with how far it is heard, and
-- the land's tune fades for whoever comes near it: all of it from a third of
-- the way in, back up at the edge, eased so it does not jump. A place not
-- told again for QUIET_FOR seconds is forgotten.

local TUNE: { [string]: string } = {
    ["core:plains"] = "plains", ["core:gorge"] = "plains",
    ["core:desert"] = "desert",
    ["core:tundra"] = "cold", ["core:peaks"] = "cold",
    ["core:ocean"] = "sea", ["core:sea"] = "sea", ["core:beach"] = "sea",
    ["core:lake"] = "sea", ["core:river"] = "sea",
}
local RANGE, GAIN = 14, 0.3
local UNDER = 10   -- this far below the ground it is a cave, and quiet
local LIFT = 2     -- over the head, so turning round does not swing it
local EVERY = 2    -- seconds between looking at the land again

type Playing = { id: number, tune: string, gain: number }
local playing: { [number]: Playing } = {}
local since = EVERY

core.event.define("music:quiet", {
    fields = { key = "string", x = "number", y = "number", z = "number", range = "number" },
    cancellable = false,
})
local QUIET_FOR = 3
local LOW = 0.04   -- what is left of the tune in the middle of somebody else's music
type Quiet = { x: number, y: number, z: number, range: number, at: number }
local quiet: { [string]: Quiet } = {}
local clock = 0.0
core.event.on("music:quiet", function(ev)
    quiet[ev.key :: string] = { x = ev.x :: number, y = ev.y :: number, z = ev.z :: number,
                                range = math.max(1, ev.range :: number), at = clock }
end)

-- How loud the land's tune may be at a place, 0..1.
local function allowed(x: number, y: number, z: number): number
    local f = 1.0
    for key, q in quiet do
        if clock - q.at > QUIET_FOR then
            quiet[key] = nil
        else
            local d = math.sqrt((x - q.x) ^ 2 + (y - q.y) ^ 2 + (z - q.z) ^ 2)
            local inner = q.range / 3
            local g = if d <= inner then LOW elseif d >= q.range then 1.0
                else LOW + (1 - LOW) * (d - inner) / (q.range - inner)
            f = math.min(f, g)
        end
    end
    return f
end

local function stop(p: number)
    local m = playing[p]
    if m then
        core.sound_loop_stop(m.id)
        playing[p] = nil
    end
end

core.event.on("core:tick", function(ev)
    clock += ev.dt
    for p, m in playing do
        local x, y, z = core.player_pos(p)
        if x and y and z then
            core.sound_loop_move(m.id, x, y + LIFT, z)
            -- Eased: about a second from full to quiet.
            local want = GAIN * allowed(x, y, z)
            if m.gain ~= want then
                local g = m.gain + (want - m.gain) * math.min(1, ev.dt * 3)
                if math.abs(g - want) < 0.01 then g = want end   -- the last of it at once, not forever
                m.gain = g
                core.sound_loop_gain(m.id, g)
            end
        end
    end
    since += ev.dt
    if since < EVERY then
        return
    end
    since = 0
    local here: { [number]: boolean } = {}
    for _, p in core.players() do
        here[p] = true
        local x, y, z = core.player_pos(p)
        local tune: string? = nil
        if x and y and z then
            local fx, fz = math.floor(x), math.floor(z)
            if y > core.terrain_height(fx, fz) - UNDER then
                tune = TUNE[core.biome(fx, fz)]
            end
        end
        local m = playing[p]
        if m and m.tune ~= tune then
            stop(p)
            m = nil
        end
        if tune and m == nil and x and y and z then
            local g = GAIN * allowed(x, y, z)
            local id = core.sound_loop("music:" .. tune, x, y + LIFT, z, RANGE, g)
            if id ~= 0 then
                playing[p] = { id = id, tune = tune, gain = g }
            end
        end
    end
    for p in playing do
        if not here[p] then
            stop(p)
        end
    end
end)
