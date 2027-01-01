--!strict
-- yafps_game: a base in the manner of modern arena shooters. Five guns -- a pistol,
-- a pump shotgun, the super shotgun, a chaingun and the plasma cannon -- and waves of
-- demons that come through the gates in the floors of yafps_core's rooms:
-- ghouls with rifles, imps that throw fire, pinkies that charge, gazers
-- that float and spit and fly round walls after whoever they hunt, and
-- harrowers, tall and bony, whose forearms loose darts that seek. Come too
-- close to any of them and it strikes instead of shooting. Ammo and medkits wait about the rooms, a kill leaves a
-- health orb, and the bigger guns turn up as the waves go on. Every model is
-- from Blender (tools/make_fps_models.py): in first person the robot's own
-- arms hold the guns.
--
-- And the chainsaw, for close work: it cuts any demon in front of the robot
-- in one go but the Guardian, which it only wounds, and a demon cut down
-- leaves ammo of every kind where it fell instead of health. Its fuel is
-- SAW_MAX uses, one back every SAW_EVERY seconds.
--
-- A gun picked up that is already in the bag is not a second one: only its
-- ammo is taken, and nothing while that ammo is full. The guns are a bag of
-- the base's own (core.own_bag): the one a player carries waits aside, so a
-- full one leaves no gun out, and the guns do not go out with them.
--
-- The SERVER decides every shot. The half on the player's machine says when the
-- trigger goes down and up and nothing else: where from and which way are the
-- server's own (core.player_pos, core.player_look), which gun is what the
-- server knows is in the hand (core.held_item), and what a shot meets is
-- core.shoot. A client that lies can only lie about when it pulled.
--
-- `side = both`: the server runs the first half, a player's machine the
-- second, and a process that is its own server runs both and calls across
-- instead of sending.

local EYE    = 1.5    -- the robot's visor, as yafps_core's core.eye_height says
local GROUND = 20     -- yafps_core's arena floor is one below this
local CENTRE = 64.5   -- the middle of the arena, in the middle of its cell

-- The guns. `every` seconds between shots while the trigger is held; each shot
-- is `pellets` bullets of `damage`, spread by up to `spread` either way, and
-- spends `cost` of `ammo` (none for the pistol, as in modern arena shooters).
type Gun = { every: number, pellets: number, damage: number, spread: number, ammo: string?, cost: number, range: number }
local GUNS: { [string]: Gun } = {
    pistol   = { every = 0.28, pellets = 1, damage = 6, spread = 0.008, ammo = nil, cost = 0, range = 80 },
    shotgun  = { every = 0.85, pellets = 9, damage = 4, spread = 0.07, ammo = "shells", cost = 1, range = 40 },
    ssg      = { every = 1.4, pellets = 20, damage = 4, spread = 0.13, ammo = "shells", cost = 2, range = 30 },
    chaingun = { every = 1 / 12, pellets = 1, damage = 4, spread = 0.03, ammo = "bullets", cost = 1, range = 80 },
    plasma      = { every = 2.2, pellets = 0, damage = 0, spread = 0, ammo = "cells", cost = 40, range = 0 },
    -- `every` is a cut's; one that finds nothing to cut is a rev, SAW_REV.
    chainsaw = { every = 0.9, pellets = 0, damage = 0, spread = 0, ammo = nil, cost = 0, range = 0 },
}
local MAX_AMMO: { [string]: number } = { bullets = 300, shells = 50, cells = 300 }

-- The CHAINSAW: SAW_MAX uses, one back every SAW_EVERY seconds; a demon whose
-- feet are within SAW_REACH across and SAW_HIGH up or down, in front, is cut.
local SAW_MAX   = 3
local SAW_EVERY = 20
local SAW_REACH = 2.6
local SAW_HIGH  = 3.0
local SAW_REV   = 0.45
local SAW_BOSS  = 150      -- what a cut takes off the Guardian
-- What a demon cut down leaves: one of each, scattered round where it fell.
local SAW_DROP: { { what: string, n: number } } = {
    { what = "ammo_bullets", n = 40 }, { what = "ammo_shells", n = 8 }, { what = "ammo_cells", n = 40 },
}

-- The PLASMA: the ball leaves 0.6 s after the trigger (the gun's charge clip),
-- flies at BALL_SPEED, bursts on the first wall or demon it meets, and then,
-- as the original's forty tracers, every demon in front of whoever fired it
-- is struck again.
local PLASMA_DELAY  = 0.6
local BALL_SPEED = 18
local BALL_LIFE  = 4
local BLAST_R    = 7
local BLAST_DMG  = 140
local RAYS       = 32
local RAY_DMG    = 16

local side    = core.side()
local serving = side ~= "client"
local drawing = side ~= "server"

local clock = 0

local function short(item: string): string
    return (string.gsub(item, "^yafps_game:", ""))
end

-- Filled in below by whichever halves this process runs.
local trigger: (number, boolean) -> () = function(_, _) end
local heard: (string) -> ()            = function(_) end

-- What the server tells one player, or everybody (player 0). Sent when there
-- is a network between them, handed straight to the drawing half when this
-- process is both.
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
    -- The base's guns are a bag of the base's own: a player comes in with the
    -- bag they carry set aside (the sandbox's blocks and tools, full or not)
    -- and an empty one for the guns, which stay here when they go out. A key
    -- won here is not the base's, and goes out with them.
    if core.own_bag then core.own_bag("yafps_game") end

    -- The trial for the Chiave dell'Assedio (mods/keys): seven waves, then the
    -- Guardian of the reactor (tools/make_fps_boss.py); its death gives the key.
    local LAST_WAVE = 7
    -- Come in by a survival site (mods/keys' keys:level), the base is that
    -- site's level: 3 + d / 2 waves and 10% more demons in each a step of d,
    -- the same base and the same Guardian. The first to come into an empty
    -- base sets it; empty again, it is the trial's seven.
    local last_wave, more = LAST_WAVE, 1.0
    -- And 15% more health a step of d (core.mob_health), from register_mob's.
    local sturdier = 1.0
    -- And from d 4 each wave has a twist, drawn as it starts: a swarm (half as
    -- many again of the small ones), the heavies (two more pinkies), or an
    -- elite (a gazer, a pinky and a harrower more).
    local twists = false
    local TWIST = { "THE SWARM", "THE HEAVIES", "THE ELITE" }
    local HP: { [string]: number } = { ghoul = 14, imp = 26, pinky = 70, gazer = 130, harrower = 90, guardian = 700 }
    for name in GUNS do
        core.register_item(`yafps_game:{name}`, 1, "", 0, 1.0, "")
        core.register_model(`yafps_game:{name}_held`, `{name}_held.gltf`)
    end

    local model: { [string]: number } = {}
    for _, n in { "imp", "pinky", "gazer", "ghoul", "fireball", "caco_ball", "bullet",
                  "plasma_ball", "ammo_bullets", "ammo_shells", "ammo_cells", "medkit", "health_orb",
                  "harrower", "harrow_dart" } do
        model[n] = core.register_model(`yafps_game:{n}`, `{n}.gltf`)
    end

    -- The demons. What they do is the engine's (core/ecs/mob.h); this says
    -- what each kind is. `spawn_on` names a block no world has, so none of them
    -- ever comes out of the dark by itself: only through a gate, in a wave.
    local NEVER = "yafps_game:never"
    -- `fire` makes a shot fly straight and slower, not drop like an arrow: the
    -- ghouls's too, bolts rather than bullets, as in modern arena shooters.
    --                  name                     model              hp   speed fight    dmg reach every drop n shot                 doors hover fire  spawn_on
    core.register_mob("yafps_game:ghoul", model.ghoul, 14,  2.6, "archer", 1, 18,  1.8, "", 1, model.bullet,    false, 0,    true,  NEVER)
    core.register_mob("yafps_game:imp",       model.imp,       26,  3.4, "archer", 2, 16,  2.2, "", 1, model.fireball,  false, 0,    true,  NEVER)
    core.register_mob("yafps_game:pinky",     model.pinky,     70,  6.5, "melee",  3, 2.0, 0.9, "", 1, 0,               false, 0,    false, NEVER)
    core.register_mob("yafps_game:gazer", model.gazer, 130, 2.2, "archer", 3, 22,  3.0, "", 1, model.caco_ball, false, 3.5,  true,  NEVER)
    core.register_mob("yafps_game:harrower",  model.harrower,  90,  3.2, "archer", 3, 26,  3.4, "", 1, model.harrow_dart, false, 0, true, NEVER)
    -- The harrower's darts seek whoever they were loosed at (core.mob_homing):
    -- faster than the robot runs (16 m/s): crossed at full speed, or a wall put between.
    if core.mob_homing then core.mob_homing("yafps_game:harrower", 2.0, 16) end
    -- Too close to shoot: a blow instead (core.mob_close) -- a rifle's butt,
    -- a claw, a bite, and the harrower's fist hardest of all.
    if core.mob_close then
        core.mob_close("yafps_game:ghoul", 2, 1.8)
        core.mob_close("yafps_game:imp", 3, 2.0)
        core.mob_close("yafps_game:gazer", 4, 2.2)
        core.mob_close("yafps_game:harrower", 5, 2.2)
    end
    model.guardian = core.register_model("yafps_game:guardian", "guardian.gltf")
    model.guardian_ball = core.register_model("yafps_game:guardian_ball", "guardian_ball.gltf")
    model.guardian_missile = core.register_model("yafps_game:guardian_missile", "guardian_missile.gltf")
    core.register_mob("yafps_game:guardian",  model.guardian,  700, 2.6, "archer", 5, 24,  1.6, "", 1, model.guardian_ball, false, 0, true, NEVER)
    for _, n in { "ghoul", "imp", "pinky", "gazer", "harrower", "guardian" } do
        core.mob_sight(`yafps_game:{n}`, 64)   -- the whole arena, and then some
    end
    -- Three that hurt nobody and are in no wave: who comes to see Pepe's bomb (mods/miccia, arena.luau).
    for _, n in { "ghoul", "imp", "pinky" } do
        core.register_mob("yafps_game:visita_" .. n, core.model_id("yafps_game:" .. n), 1000, 5.2, "worker", 0, 1, 1, "", 1, nil, false, nil, false, NEVER)
    end

    -- Where the demons come through (yafps_core's gates) and where things lie,
    -- relative to its middle and floor (y up from the floor; the ledges and
    -- catwalks are 5 up, the reactor's stair 10 at the top).
    local GATES = { {10, 3}, {-6, 3}, {0, 32}, {34, 7}, {22, -7}, {-24, 6}, {-31, -6} }
    local PADS: { { what: string, x: number, y: number?, z: number } } = {
        { what = "ammo_bullets", x = 10, z = -10 },        { what = "ammo_shells", x = -8, z = -10 },
        { what = "medkit", x = 0, y = 5, z = 13 },          { what = "ammo_cells", x = -13, y = 5, z = 0 },
        { what = "ammo_bullets", x = -22, z = -8 },        { what = "ammo_shells", x = -22, z = 8 },
        { what = "medkit", x = -33, z = 8 },
        { what = "ammo_shells", x = -10, y = 5, z = 34 },  { what = "ammo_bullets", x = 10, y = 5, z = 22 },
        { what = "medkit", x = 6, z = 34 },
        { what = "ammo_cells", x = 34, z = -7 },           { what = "medkit", x = 22, z = 7 },
    }
    -- The bigger guns, where and from which wave: the super shotgun on the
    -- foundry's bridge, the chaingun on the hub's platform, the plasma cannon at the top of
    -- the reactor's stair.
    local GUN_AT = {
        { gun = "ssg", wave = 1, x = 0, y = 5, z = 28 },
        { gun = "chaingun", wave = 2, x = 0, y = 2, z = 0 },
        { gun = "plasma", wave = 4, x = 25, y = 10, z = 3 },
    }
    local GIVES: { [string]: { ammo: string?, n: number?, heal: number? } } = {
        ammo_bullets = { ammo = "bullets", n = 60 }, ammo_shells = { ammo = "shells", n = 12 },
        ammo_cells = { ammo = "cells", n = 80 }, medkit = { heal = 8 }, health_orb = { heal = 2 },
    }

    -- Things on the floor and balls in flight are the mod's own entities, seen
    -- by everybody (core.ecs.visible) wearing their model.
    local PICKUP = "yafps_game:pickup"
    local BALL   = "yafps_game:ball"
    core.ecs.component(PICKUP, { "pad" })
    core.ecs.component(BALL, { "vx", "vy", "vz", "owner", "t" })

    type Shooter = { ammo: { [string]: number }, kills: number, held: boolean,
                     next_fire: number, plasma_at: number, dry: boolean,
                     saw: number, saw_t: number }   -- the chainsaw's uses, and the seconds towards the next
    -- id -> { what = name, pad = index or nil, gun = name or nil, n = an amount other than GIVES' }
    local pickups: { [number]: { what: string, pad: number?, gun: string?, n: number? } } = {}
    local balls: { [number]: boolean } = {}   -- id -> true
    -- The Guardian's missiles (its super move, below), flown here as the balls
    -- are: they seek the player they were loosed at, and can be shot down.
    local MISSILE = "yafps_game:missile"
    core.ecs.component(MISSILE, { "vx", "vy", "vz", "target", "t" })
    local missiles: { [number]: boolean } = {}
    -- How many of them are shot down and not yet burst (step_missiles bursts
    -- them), near `at` or anywhere: a kill or a blast that was only a missile
    -- is not counted as a demon.
    local function missiles_shot(at: {number}?): number
        local n = 0
        for id in missiles do
            local hp = core.ecs.health(id)
            if hp ~= nil and hp <= 0 then
                local x, y, z = core.ecs.get(id, "x"), core.ecs.get(id, "y"), core.ecs.get(id, "z")
                if at == nil or (x and y and z and (x - at[1]) ^ 2 + (y + 0.15 - at[2]) ^ 2 + (z - at[3]) ^ 2 < 4) then
                    n += 1
                end
            end
        end
        return n
    end
    local players: { [number]: Shooter } = {}   -- player id -> state, below

    local function spawn_pickup(what: string, x: number, y: number, z: number, pad: number?, gun: string?, n: number?): boolean
        local id = core.ecs.spawn(PICKUP, x, y, z)
        if id == nil then
            return false   -- no session table yet: entities need a listening server
        end
        core.ecs.visible(id, true)
        core.ecs.model(id, if gun then core.model_id(`yafps_game:{gun}_held`) else model[what])
        pickups[id] = { what = what, pad = pad, gun = gun, n = n }
        return true
    end

    -- Sounds (tools/make_fps_sounds.py), heard by everybody near the place;
    -- the demons' own are the engine's, by their file names.
    local function sound(name: string, x: number, y: number, z: number)
        core.play_sound(`yafps_game:{name}`, x, y, z)
    end
    local function sound_all(name: string)
        for _, p in core.players() do
            local x, y, z = core.player_pos(p)
            if x then sound(name, x, y + EYE, z) end
        end
    end

    local function ammo_line(s: Shooter): string
        return string.format("ammo %d %d %d %d %d %.2f", s.ammo.bullets, s.ammo.shells, s.ammo.cells, s.kills,
                             s.saw, s.saw_t / SAW_EVERY)
    end

    local function add_ammo(s: Shooter, kind: string, n: number)
        s.ammo[kind] = math.min(MAX_AMMO[kind], s.ammo[kind] + n)
    end

    -- ---------------------------------------------------------------- waves

    local wave      = 0
    local state     = "rest"     -- rest: counting down to a wave; fight: a wave is on
    local next_at   = 0          -- when the wave starts, or the next of it comes through
    local to_spawn: { string } = {}       -- kinds still to come through this wave
    local left_said = -1
    local gun_out: { [string]: boolean } = { ssg = false, chaingun = false, plasma = false }
    local TITLE: { [string]: string } = { ssg = "THE SUPER SHOTGUN", chaingun = "THE CHAINGUN", plasma = "THE plasma cannon" }

    local function alive(): number
        return core.monsters_near(CENTRE, GROUND, CENTRE, 70)
    end

    local function start_wave()
        wave += 1
        to_spawn = {}
        local function add(kind: string, n: number)
            for _ = 1, n do
                table.insert(to_spawn, kind)
            end
        end
        add("ghoul", math.ceil(math.min(2 + wave, 8) * more))
        add("imp", math.ceil(math.min(wave, 6) * more))
        add("pinky", math.ceil(math.min(wave // 2, 4) * more))
        add("gazer", math.ceil(math.min((wave - 1) // 2, 3) * more))
        if wave >= 3 then add("harrower", math.ceil(math.min((wave - 1) // 2, 3) * more)) end
        local twist = if twists then math.random(1, #TWIST) else 0
        if twist == 1 then
            add("ghoul", math.ceil(math.min(2 + wave, 8) * more * 0.5))
            add("imp", math.ceil(math.min(wave, 6) * more * 0.5))
        elseif twist == 2 then
            add("pinky", 2)
        elseif twist == 3 then
            add("gazer", 1)
            add("pinky", 1)
            add("harrower", 1)
        end
        -- Shuffled, so a wave does not come through a kind at a time.
        for i = #to_spawn, 2, -1 do
            local j = math.random(1, i)
            to_spawn[i], to_spawn[j] = to_spawn[j], to_spawn[i]
        end
        state, next_at = "fight", clock
        tell(0, `wave {wave} {#to_spawn}`)
        sound_all("wave")
        if twist > 0 then tell(0, `msg WAVE {wave}: {TWIST[twist]}`) end
        core.log(`yafps_game: wave {wave}, {#to_spawn} demons`)

        -- The bigger guns turn up, each from its wave on, one at a time.
        for _, g in GUN_AT do
            if wave >= g.wave and not gun_out[g.gun] and
               spawn_pickup(g.gun, CENTRE + g.x, GROUND + g.y + 0.3, CENTRE + g.z, nil, g.gun) then
                gun_out[g.gun] = true
                tell(0, `msg {TITLE[g.gun]} HAS APPEARED`)
            end
        end
        -- And every pad not holding its thing gets it back.
        local held = {}
        for _, p in pickups do
            if p.pad then
                held[p.pad] = true
            end
        end
        for i, pad in PADS do
            if not held[i] then
                spawn_pickup(pad.what, CENTRE + pad.x, GROUND + (pad.y or 0), CENTRE + pad.z, i)
            end
        end
    end

    -- The Guardian: out of the reactor's east gate once the last wave is
    -- cleared. Dead, every player here has passed the trial (mods/keys' altar).
    local guardian = 0
    -- Its steel (tools/make_fps_boss.py): a footfall every stride, and every
    -- so often the super move -- it stands, the rack on its back goes up and
    -- eight missiles leave it one after another, seeking whoever it saw. More
    -- often once it is down to half.
    local SUPER_FIRST, SUPER_EVERY, SUPER_LEN, STRIDE = 6, 14, 2.6, 1.55
    local MISSILE_SPEED, MISSILE_TURN, MISSILE_LIFE, MISSILE_DMG, MISSILES = 13, 2.4, 7, 2, 8
    local g_walked, g_last_x, g_last_z = 0, nil :: number?, nil :: number?
    local super_at = 0
    local volley: { t0: number, target: number, n: number }? = nil

    -- The nearest player it sees from the top of its rack, or nil.
    local function guardian_sees(gx: number, gy: number, gz: number): number?
        local best, near = nil, 40.0
        for _, p in core.players() do
            local px, py, pz = core.player_pos(p)
            if px then
                local dx, dy, dz = px - gx, py + 1.2 - (gy + 2.6), pz - gz
                local d = math.sqrt(dx * dx + dy * dy + dz * dz)
                if d < near then
                    local _, _, _, wall = core.raycast(gx, gy + 2.6, gz, dx, dy, dz, d)
                    if wall == nil then
                        best, near = p, d
                    end
                end
            end
        end
        return best
    end

    local function launch_missile(gx: number, gy: number, gz: number, target: number, i: number)
        local px, _, pz = core.player_pos(target)
        local fx, fz = 0, 1
        if px then
            local l = math.sqrt((px - gx) ^ 2 + (pz - gz) ^ 2)
            if l > 0.01 then fx, fz = (px - gx) / l, (pz - gz) / l end
        end
        -- Out of the tubes behind its head, up and fanned out to the sides.
        local side = (i % 2 == 0) and 1 or -1
        local spread = side * (1.5 + (i // 2) * 1.0)
        local x, y, z = gx - fx * 0.45, gy + 2.9, gz - fz * 0.45
        local id = core.ecs.spawn(MISSILE, x, y, z)
        if id == nil then
            return
        end
        core.ecs.set(id, "vx", fx * 1.5 - fz * spread)
        core.ecs.set(id, "vy", 8)
        core.ecs.set(id, "vz", fz * 1.5 + fx * spread)
        core.ecs.set(id, "target", target)
        core.ecs.set(id, "t", 0)
        core.ecs.visible(id, true)
        core.ecs.model(id, model.guardian_missile)
        core.ecs.health(id, 4)
        core.ecs.box(id, 0.35, 0.5)
        missiles[id] = true
        sound("guardian_missile", x, y, z)
    end

    local function step_guardian()
        local gx, gy, gz = core.mob_pos(guardian)
        if gx ~= nil then
            -- A footfall a stride.
            if g_last_x ~= nil and g_last_z ~= nil then
                g_walked += math.sqrt((gx - g_last_x) ^ 2 + (gz - g_last_z) ^ 2)
                if g_walked >= STRIDE then
                    g_walked = 0
                    sound("guardian_step", gx, gy, gz)
                end
            end
            g_last_x, g_last_z = gx, gz
            -- The super move, and its missiles at the beats the clip flashes.
            if volley == nil and clock >= super_at then
                local target = guardian_sees(gx, gy, gz)
                if target and core.mob_pose and core.mob_pose(guardian, "super", SUPER_LEN) then
                    volley = { t0 = clock, target = target, n = 0 }
                    sound("guardian_super", gx, gy + 2, gz)
                    tell(0, "msg INCOMING MISSILES")
                    local hurt = (core.mob_life(guardian) or 0) < HP.guardian * sturdier * 0.5
                    super_at = clock + (if hurt then SUPER_EVERY * 0.65 else SUPER_EVERY) + math.random() * 4
                else
                    super_at = clock + 1
                end
            end
            local v = volley
            if v then
                while v.n < MISSILES and clock >= v.t0 + SUPER_LEN * (0.30 + v.n * 0.06) do
                    launch_missile(gx, gy, gz, v.target, v.n)
                    v.n += 1
                end
                if v.n >= MISSILES then volley = nil end
            end
            return
        end
        guardian = 0
        volley = nil
        state = "done"
        tell(0, "msg THE GUARDIAN HAS FALLEN")
        for _, p in core.players() do
            core.event.emit("keys:earned", { player = p, key = "arena" })
        end
        core.log("yafps_game: the guardian is dead")
    end

    -- Straight to the Guardian, the waves skipped: a level that wants only the
    -- fight with it, or a test (tests and rigs emit it once a player is in).
    core.event.define("yafps_game:guardian_now", { fields = {}, cancellable = false })
    local guardian_now = false
    core.event.on("yafps_game:guardian_now", function()
        guardian_now = true
    end)
    -- And by hand: /boss, for whoever runs the world (on a phone's own world,
    -- its one player).
    core.command("boss", "-- the Guardian now, the waves skipped", "admin")
    core.event.on("core:command", function(ev)
        if ev.name == "boss" then
            guardian_now = true
            core.chat(ev.player, "The Guardian is coming out of the reactor's east gate.")
        end
    end)

    local LISTENS: { [number]: boolean } = {}
    core.event.on("core:world_ready", function()
        -- from the catwalks down is a way like another: cushioned boots for everybody (mods/falls)
        pcall(core.event.emit, "falls:shod", {})
        pcall(function() core.event.on("miccia:talk", function(ev) LISTENS[ev.player] = if ev.on then true else nil :: any end) end)
    end)
    local function step_waves(anybody: boolean)
        if not anybody then
            -- Nobody here: the engine lets the demons go, and the next player
            -- starts from the first wave.
            wave, state, next_at, to_spawn = 0, "rest", clock + 5, {}
            guardian = 0   -- the engine lets it go with the rest
            last_wave, more, sturdier, twists = LAST_WAVE, 1.0, 1.0, false
            return
        end
        if state == "done" then
            return
        end
        if state == "guardian" then
            step_guardian()
            return
        end
        -- No wave goes on while somebody is told something by those two (mods/miccia): the demons near them are gone, and
        -- would be beaten for nothing.
        if next(LISTENS) then
            next_at = math.max(next_at, clock + 4)
            return
        end
        if guardian_now then   -- (not while it is out: that returned above)
            guardian_now = false
            wave, state, next_at, to_spawn = last_wave, "rest", clock, {}
            tell(0, `wave {wave} 0`)   -- the HUD's count, without the banner
        end
        if state == "rest" then
            if clock >= next_at and wave >= last_wave then
                guardian = core.spawn_mob("yafps_game:guardian", CENTRE + 34, GROUND, CENTRE + 7)
                if guardian ~= 0 and sturdier > 1 then core.mob_health(guardian, math.floor(HP.guardian * sturdier)) end
                if guardian ~= 0 then
                    super_at, volley, g_last_x, g_last_z, g_walked = clock + SUPER_FIRST, nil, nil, nil, 0
                    state = "guardian"
                    tell(0, `gate {CENTRE + 34} {GROUND} {CENTRE + 7}`)
                    sound("gate", CENTRE + 34, GROUND + 1, CENTRE + 7)
                    tell(0, "msg THE GUARDIAN OF THE REACTOR")
                    core.log("yafps_game: the guardian is out")
                end
            elseif clock >= next_at then
                start_wave()
            end
            return
        end
        if #to_spawn > 0 then
            if clock >= next_at then
                local kind = table.remove(to_spawn) :: string
                local g = GATES[math.random(1, #GATES)]
                local m = core.spawn_mob(`yafps_game:{kind}`, CENTRE + g[1], GROUND, CENTRE + g[2])
                if m ~= 0 and sturdier > 1 then core.mob_health(m, math.floor(HP[kind] * sturdier)) end
                tell(0, `gate {CENTRE + g[1]} {GROUND} {CENTRE + g[2]}`)
                sound("gate", CENTRE + g[1], GROUND + 1, CENTRE + g[2])
                next_at = clock + 0.7
            end
            return
        end
        local n = alive()
        if n ~= left_said then
            left_said = n
            tell(0, `left {n}`)
        end
        if n == 0 then
            state, next_at = "rest", clock + 8
            tell(0, `clear {wave}`)
            sound_all("clear")
        end
    end

    core.event.on("keys:level", function(ev)
        if wave == 0 then
            last_wave, more = 3 + ev.d // 2, 1 + 0.1 * (ev.d - 1)
            sturdier = 1 + 0.15 * (ev.d - 1)
            twists = ev.d >= 4
            core.log(`yafps_game: a site's level, d {ev.d}: {last_wave} waves, x{more} demons`)
        end
    end)

    -- ---------------------------------------------------------------- shooting

    local function jitter(d: {number}, spread: number): {number}
        if spread <= 0 then
            return d
        end
        local x = d[1] + (math.random() * 2 - 1) * spread
        local y = d[2] + (math.random() * 2 - 1) * spread
        local z = d[3] + (math.random() * 2 - 1) * spread
        local l = math.sqrt(x * x + y * y + z * z)
        return { x / l, y / l, z / l }
    end

    local function killed(p: number, at: {number})
        if missiles_shot(at) > 0 then
            return   -- a missile shot down: it bursts, and is no kill
        end
        local s = players[p]
        if s then
            s.kills += 1
            tell(p, ammo_line(s))
        end
        -- Modern arena shooters' reward for a kill: health, where it fell.
        spawn_pickup("health_orb", at[1], math.max(GROUND, at[2] - 0.8), at[3])
    end

    -- One bullet from o along d: what it struck, and the tracer everybody sees.
    local function bullet(p: number, o: {number}, d: {number}, range: number, damage: number, kind: string)
        local far = range
        local _, _, _, wall = core.raycast(o[1], o[2], o[3], d[1], d[2], d[3], range)
        if wall ~= nil then
            far = wall
        end
        local dist, dead = core.shoot(o[1], o[2], o[3], d[1], d[2], d[3], far, damage)
        if dist ~= nil then
            far = dist
        end
        local e = { o[1] + d[1] * far, o[2] + d[2] * far, o[3] + d[3] * far }
        if dead then
            killed(p, e)
        end
        tell(0, string.format("%s %.2f %.2f %.2f %.2f %.2f %.2f %d", kind, o[1], o[2], o[3],
                              e[1], e[2], e[3], if dist ~= nil then 1 else 0))
    end

    local function launch_ball(p: number)
        local x, y, z = core.player_pos(p)
        local dx, dy, dz = core.player_look(p)
        if x == nil or dx == nil then
            return
        end
        local id = core.ecs.spawn(BALL, x + dx * 0.8, y + EYE - 0.4 + dy * 0.8, z + dz * 0.8)
        if id == nil then
            return
        end
        core.ecs.set(id, "vx", dx * BALL_SPEED)
        core.ecs.set(id, "vy", dy * BALL_SPEED)
        core.ecs.set(id, "vz", dz * BALL_SPEED)
        core.ecs.set(id, "owner", p)
        core.ecs.set(id, "t", 0)
        core.ecs.visible(id, true)
        core.ecs.model(id, model.plasma_ball)
        balls[id] = true
    end

    -- The ball bursts: the blast, then the tracers from whoever fired it, fanned
    -- across the way they are looking.
    local function burst(id: number, x: number, y: number, z: number)
        balls[id] = nil
        local owner = core.ecs.get(id, "owner") or 0
        core.ecs.kill(id)
        local dead = core.blast(x, y, z, BLAST_R, BLAST_DMG)
        dead = math.max(0, dead - missiles_shot(nil))
        tell(0, string.format("boom %.2f %.2f %.2f", x, y, z))
        sound("boom", x, y, z)
        local s = players[owner]
        if s and dead > 0 then
            s.kills += dead
            tell(owner, ammo_line(s))
        end
        local px, py, pz = core.player_pos(owner)
        local dx, dy, dz = core.player_look(owner)
        if px == nil or dx == nil then
            return
        end
        local yaw = math.atan2(dx, dz)
        local o = { px, py + EYE, pz }
        for i = 0, RAYS - 1 do
            local a = yaw + (i / (RAYS - 1) - 0.5) * math.rad(90)
            local d = { math.sin(a), dy * 0.5 + (math.random() - 0.5) * 0.1, math.cos(a) }
            local l = math.sqrt(d[1] * d[1] + d[2] * d[2] + d[3] * d[3])
            d = { d[1] / l, d[2] / l, d[3] / l }
            local dist, dead_one = core.shoot(o[1], o[2], o[3], d[1], d[2], d[3], 40, RAY_DMG)
            if dist ~= nil then
                local e = { o[1] + d[1] * dist, o[2] + d[2] * dist, o[3] + d[3] * dist }
                if dead_one then
                    killed(owner, e)
                end
                tell(0, string.format("ray %.2f %.2f %.2f %.2f %.2f %.2f 1", o[1], o[2], o[3],
                                      e[1], e[2], e[3]))
            end
        end
    end

    local function step_balls(dt: number)
        for id in balls do
            local x, y, z = core.ecs.get(id, "x"), core.ecs.get(id, "y") :: number, core.ecs.get(id, "z") :: number
            if x == nil then
                balls[id] = nil
                continue
            end
            local vx, vy, vz = core.ecs.get(id, "vx") :: number, core.ecs.get(id, "vy") :: number, core.ecs.get(id, "vz") :: number
            local t = core.ecs.get(id, "t") :: number + dt
            core.ecs.set(id, "t", t)
            local cy = y + 0.4   -- the middle of the ball; its feet are at y
            local step = BALL_SPEED * dt
            local _, _, _, wall = core.raycast(x, cy, z, vx, vy, vz, step)
            if wall ~= nil then
                local f = wall / BALL_SPEED
                burst(id, x + vx * f, cy + vy * f, z + vz * f)
            elseif core.monsters_near(x, cy - 0.9, z, 1.4) > 0 or t > BALL_LIFE then
                burst(id, x, cy, z)
            else
                core.ecs.set(id, "x", x + vx * dt)
                core.ecs.set(id, "y", y + vy * dt)
                core.ecs.set(id, "z", z + vz * dt)
            end
        end
    end

    local function missile_boom(id: number, x: number, y: number, z: number)
        missiles[id] = nil
        core.ecs.kill(id)
        tell(0, string.format("mboom %.2f %.2f %.2f", x, y, z))
        sound("missile_boom", x, y, z)
    end

    -- The missiles shot down (core.ecs.health at 0, by a bullet, a pellet or a
    -- plasma blast): they burst where they are. How many, so a blast's kills
    -- and a bullet's kill are not counted for them.
    local function missiles_down(near: {number}?): number
        local n = 0
        for id in missiles do
            local hp = core.ecs.health(id)
            if hp ~= nil and hp <= 0 then
                local x, y, z = core.ecs.get(id, "x") :: number, core.ecs.get(id, "y") :: number, core.ecs.get(id, "z") :: number
                if near == nil or (x - near[1]) ^ 2 + (y + 0.15 - near[2]) ^ 2 + (z - near[3]) ^ 2 < 4 then
                    n += 1
                    missile_boom(id, x, y + 0.15, z)
                end
            end
        end
        return n
    end

    local function step_missiles(dt: number)
        for id in missiles do
            local x = core.ecs.get(id, "x")
            if x == nil then
                missiles[id] = nil
                continue
            end
            local y, z = core.ecs.get(id, "y") :: number, core.ecs.get(id, "z") :: number
            local vx, vy, vz = core.ecs.get(id, "vx") :: number, core.ecs.get(id, "vy") :: number, core.ecs.get(id, "vz") :: number
            local t = core.ecs.get(id, "t") :: number + dt
            core.ecs.set(id, "t", t)
            local cy = y + 0.15
            -- Up out of the tube for a moment, then turned towards their chest
            -- at most MISSILE_TURN a second, speeding up to MISSILE_SPEED.
            local speed = math.sqrt(vx * vx + vy * vy + vz * vz)
            local target = core.ecs.get(id, "target") :: number
            local px, py, pz = core.player_pos(target)
            if t > 0.3 and px ~= nil and speed > 0.01 then
                local gx, gy, gz = px - x, py + 1.1 - cy, pz - z
                local gl = math.sqrt(gx * gx + gy * gy + gz * gz)
                if gl > 0.01 then
                    local ux, uy, uz = vx / speed, vy / speed, vz / speed
                    gx, gy, gz = gx / gl, gy / gl, gz / gl
                    local ang = math.acos(math.clamp(ux * gx + uy * gy + uz * gz, -1, 1))
                    local f = if ang <= MISSILE_TURN * dt then 1 else MISSILE_TURN * dt / ang
                    local nx, ny, nz = ux + (gx - ux) * f, uy + (gy - uy) * f, uz + (gz - uz) * f
                    local nl = math.sqrt(nx * nx + ny * ny + nz * nz)
                    if nl > 0.0001 then
                        speed = math.min(MISSILE_SPEED, speed + 10 * dt)
                        vx, vy, vz = nx / nl * speed, ny / nl * speed, nz / nl * speed
                        core.ecs.set(id, "vx", vx)
                        core.ecs.set(id, "vy", vy)
                        core.ecs.set(id, "vz", vz)
                    end
                end
            end
            local step = speed * dt
            local _, _, _, wall = core.raycast(x, cy, z, vx, vy, vz, step)
            local struck = nil
            for _, p in core.players() do
                local qx, qy, qz = core.player_pos(p)
                if qx and (qx - x) ^ 2 + (qy + 0.9 - cy) ^ 2 + (qz - z) ^ 2 < 1.0 then
                    struck = p
                    break
                end
            end
            if struck then
                core.damage(struck, MISSILE_DMG)
                missile_boom(id, x, cy, z)
            elseif wall ~= nil then
                local f = wall / math.max(speed, 0.01)
                missile_boom(id, x + vx * f, cy + vy * f, z + vz * f)
            elseif t > MISSILE_LIFE then
                missile_boom(id, x, cy, z)
            else
                core.ecs.set(id, "x", x + vx * dt)
                core.ecs.set(id, "y", y + vy * dt)
                core.ecs.set(id, "z", z + vz * dt)
                core.ecs.set(id, "yaw", math.atan2(vx, -vz))
            end
        end
        missiles_down(nil)
    end

    -- The demon the chainsaw would cut: the nearest whose feet are in reach and
    -- in front of the way the player looks, or 0.
    local function saw_target(x: number, y: number, z: number, dx: number, dz: number): number
        local l = math.sqrt(dx * dx + dz * dz)
        if l < 0.01 then
            dx, dz, l = 0, 1, 1   -- looking straight up or down: whatever is close
        end
        for _, id in core.mob_ids(x, y, z, SAW_REACH + SAW_HIGH) do
            local mx, my, mz = core.mob_pos(id)
            if mx ~= nil and string.find(core.mob_kind(id), "^yafps_game:") then
                local ox, oz = mx - x, mz - z
                local d = math.sqrt(ox * ox + oz * oz)
                if d <= SAW_REACH and math.abs(my - y) <= SAW_HIGH and
                   (d < 0.8 or (ox * dx + oz * dz) / (d * l) > 0.5) then
                    return id
                end
            end
        end
        return 0
    end

    local function saw(p: number, s: Shooter)
        local x, y, z = core.player_pos(p)
        local dx, _, dz = core.player_look(p)
        if x == nil or dx == nil then
            return
        end
        local id = saw_target(x, y, z, dx, dz)
        if id == 0 or s.saw < 1 then
            -- Nothing in reach, or no fuel: a rev, or the dry click, and no use spent.
            s.next_fire = clock + SAW_REV
            if s.saw < 1 then
                if not s.dry then
                    s.dry = true
                    tell(p, "dry")
                    sound("dry", x, y + EYE, z)
                end
            else
                tell(p, "fired chainsaw_rev")
                sound("chainsaw_rev", x, y + EYE, z)
            end
            return
        end
        s.saw -= 1
        s.next_fire = clock + GUNS.chainsaw.every
        local mx, my, mz = core.mob_pos(id)
        local hp = core.mob_life(id) or 0
        local boss = core.mob_kind(id) == "yafps_game:guardian"
        local struck = core.mob_hurt(id, if boss then SAW_BOSS else hp + 1, x, z)
        tell(p, "fired chainsaw")
        sound("chainsaw", x, y + EYE, z)
        if struck == 2 and mx ~= nil then
            s.kills += 1
            -- On the floor under it: a gazer is cut down in the air.
            local _, _, _, fall = core.raycast(mx, my + 0.5, mz, 0, -1, 0, 12)
            local floor = if fall ~= nil then my + 0.5 - fall else math.max(GROUND, my)
            for i, d in SAW_DROP do
                local a = (i - 1) * 2 * math.pi / #SAW_DROP + math.random() * 0.5
                spawn_pickup(d.what, mx + math.cos(a) * 0.7, floor, mz + math.sin(a) * 0.7, nil, nil, d.n)
            end
            tell(0, string.format("cut %.2f %.2f %.2f", mx, my + 1.0, mz))
        end
        tell(p, ammo_line(s))
    end

    local function fire(p: number, s: Shooter)
        local gun = short(core.held_item(p))
        local g = GUNS[gun]
        if g == nil then
            return
        end
        if gun == "chainsaw" then
            saw(p, s)
            return
        end
        if g.ammo and s.ammo[g.ammo] < g.cost then
            if not s.dry then
                s.dry = true
                tell(p, "dry")
                local x, y, z = core.player_pos(p)
                if x then sound("dry", x, y + EYE, z) end
            end
            return
        end
        s.next_fire = clock + g.every
        if g.ammo then
            s.ammo[g.ammo] -= g.cost
            tell(p, ammo_line(s))
        end
        tell(p, `fired {gun}`)
        local px, py, pz = core.player_pos(p)
        if px then sound(gun, px, py + EYE, pz) end
        if gun == "plasma" then
            s.plasma_at = clock + PLASMA_DELAY
            return
        end

        local x, y, z = core.player_pos(p)
        local dx, dy, dz = core.player_look(p)
        if x == nil or dx == nil then
            return
        end
        local o = { x, y + EYE, z }
        for _ = 1, g.pellets do
            bullet(p, o, jitter({ dx, dy, dz }, g.spread), g.range, g.damage,
                   if gun == "shotgun" or gun == "ssg" then "pellet" else "shot")
        end
    end

    trigger = function(p: number, down: boolean)
        local s = players[p]
        if s ~= nil then
            s.held = down
            s.dry = false
        end
    end

    core.event.on("core:net_message", function(ev)
        if ev.text == "fire1" then
            trigger(ev.player :: number, true)
        elseif ev.text == "fire0" then
            trigger(ev.player :: number, false)
        end
    end)

    -- ---------------------------------------------------------------- the tick

    local function step_pickups()
        for id, p in pickups do
            local tx, ty, tz = core.ecs.get(id, "x"), core.ecs.get(id, "y") :: number, core.ecs.get(id, "z") :: number
            if tx == nil then
                pickups[id] = nil
                continue
            end
            for pl, s in players do
                local x, y, z = core.player_pos(pl)
                if x ~= nil and (x - tx) ^ 2 + (z - tz) ^ 2 < 1.6 and math.abs(y - ty) < 1.8 then
                    local took = false
                    local got = p.gun or p.what
                    if p.gun then
                        local kind = GUNS[p.gun].ammo :: string
                        local n = if p.gun == "plasma" then 80 elseif p.gun == "ssg" then 12 else 100
                        if core.bag_count(pl, `yafps_game:{p.gun}`) == 0 then
                            core.give_item(pl, `yafps_game:{p.gun}`, 1)
                            add_ammo(s, kind, n)
                            took = true
                        elseif s.ammo[kind] < MAX_AMMO[kind] then
                            -- One already in the bag: its ammo, and not a second gun.
                            add_ammo(s, kind, n)
                            took, got = true, `ammo_{kind}`
                        end
                        if took then
                            gun_out[p.gun] = false
                        end
                    else
                        local give = GIVES[p.what]
                        if give.heal then
                            -- Left lying there by somebody who does not need it.
                            if core.health(pl) < 20 then
                                core.heal(pl, give.heal)
                                took = true
                            end
                        elseif s.ammo[give.ammo :: string] < MAX_AMMO[give.ammo :: string] then
                            add_ammo(s, give.ammo :: string, p.n or give.n :: number)
                            took = true
                        end
                    end
                    if took then
                        pickups[id] = nil
                        core.ecs.kill(id)
                        tell(pl, ammo_line(s))
                        tell(pl, `got {got}`)
                        sound(if got == p.gun then "weapon" else "pickup", tx, ty + 0.5, tz)
                        break
                    end
                end
            end
        end
    end

    function server_step(dt: number)
        -- Who is here: a new player gets the pistol and the shotgun, some ammo,
        -- and is told so; one who has left stops being kept.
        local here = {}
        local anybody = false
        for _, p in core.players() do
            here[p] = true
            anybody = true
            local s = players[p]
            if s == nil then
                s = { ammo = { bullets = 50, shells = 16, cells = 0 }, kills = 0, held = false,
                      next_fire = 0, plasma_at = 0, dry = false, saw = SAW_MAX, saw_t = 0 }
                players[p] = s
                -- The base's own bag is empty each time they come in: the
                -- first guns, in the first squares, every time.
                for _, gun in { "pistol", "shotgun", "chainsaw" } do
                    if core.bag_count(p, `yafps_game:{gun}`) == 0 then
                        core.give_item(p, `yafps_game:{gun}`, 1)
                    end
                end
                -- One of each gun: the copies a bag gathered before a gun
                -- already held was only its ammo go back.
                for gun in GUNS do
                    local extra = core.bag_count(p, `yafps_game:{gun}`) - 1
                    if extra > 0 then
                        core.take_item(p, `yafps_game:{gun}`, extra)
                    end
                end
                tell(p, ammo_line(s))
                if wave > 0 then
                    tell(p, `wave {wave} 0`)
                end
            end
            if s.held and clock >= s.next_fire then
                fire(p, s)
            end
            if s.saw < SAW_MAX then
                s.saw_t += dt
                if s.saw_t >= SAW_EVERY then
                    s.saw, s.saw_t = s.saw + 1, 0
                    tell(p, ammo_line(s))
                    if s.saw == 1 then tell(p, "saw_back") end
                end
            end
            if s.plasma_at > 0 and clock >= s.plasma_at then
                s.plasma_at = 0
                launch_ball(p)
            end
        end
        for p in players do
            if not here[p] then
                players[p] = nil
            end
        end

        step_waves(anybody)
        step_balls(dt)
        step_missiles(dt)
        step_pickups()
    end
end

-- ===================================================== the player's machine

if drawing then
    -- The base's own least light, cold: where no panel reaches it is dim, not
    -- black (it was, on a phone: 2026-12-08). core.world_glow is newer than
    -- some clients.
    if core.world_glow then core.world_glow(0.09, 0.1, 0.12) end

    local tracers: { { o: { number }, e: { number }, left: number, r: number, g: number, b: number,
                       size: number, hit: boolean } } = {}   -- { o, e, left, r, g, b, size }
    local bursts: { { x: number, y: number, z: number, left: number, red: boolean?, cut: boolean?, small: boolean? } } = {}   -- { x, y, z, left }
    local ammo    = { bullets = 0, shells = 0, cells = 0 }
    local kills   = 0
    local saw, saw_part = SAW_MAX, 0   -- the chainsaw's uses, and how far to the next (0..1)
    local wave    = 0
    local left    = -1
    local banner, banner_left = "", 0
    local notice, notice_left = "", 0
    local dry_left = 0
    local hand = ""

    local function say_banner(text: string, seconds: number)
        banner, banner_left = text, seconds
    end

    heard = function(text: string)
        local w = string.split(text, " ")
        local what = w[1]
        if (what == "shot" or what == "pellet" or what == "ray") and #w == 8 then
            local green = what == "ray"
            table.insert(tracers, {
                o = { tonumber(w[2]) :: number, tonumber(w[3]) :: number, tonumber(w[4]) :: number },
                e = { tonumber(w[5]) :: number, tonumber(w[6]) :: number, tonumber(w[7]) :: number },
                left = if green then 0.35 else 0.06,
                r = if green then 90 else 255, g = if green then 255 else 225, b = if green then 80 else 140,
                size = if green then 0.12 else 0.05,
                hit = w[8] == "1",
            })
        elseif what == "boom" then
            table.insert(bursts, { x = tonumber(w[2]) :: number, y = tonumber(w[3]) :: number, z = tonumber(w[4]) :: number, left = 0.6 })
        elseif what == "mboom" then   -- one of the Guardian's missiles
            table.insert(bursts, { x = tonumber(w[2]) :: number, y = tonumber(w[3]) :: number, z = tonumber(w[4]) :: number, left = 0.45, small = true })
        elseif what == "cut" then
            table.insert(bursts, { x = tonumber(w[2]) :: number, y = tonumber(w[3]) :: number, z = tonumber(w[4]) :: number, left = 0.4, cut = true })
        elseif what == "saw_back" then
            notice, notice_left = "CHAINSAW READY", 1.5
        elseif what == "gate" then
            table.insert(bursts, { x = tonumber(w[2]) :: number, y = tonumber(w[3]) :: number, z = tonumber(w[4]) :: number, left = 0.5, red = true })
        elseif what == "fired" then
            core.arms_clip(`fire_{w[2]}`)
        elseif what == "ammo" then
            ammo.bullets, ammo.shells, ammo.cells = tonumber(w[2]) or 0, tonumber(w[3]) or 0, tonumber(w[4]) or 0
            kills = tonumber(w[5]) or kills
            saw, saw_part = tonumber(w[6]) or saw, tonumber(w[7]) or saw_part
        elseif what == "wave" then
            wave = tonumber(w[2]) or wave
            if (tonumber(w[3]) or 0) > 0 then
                say_banner(`WAVE {wave}`, 2.5)
            end
            left = -1
        elseif what == "left" then
            left = tonumber(w[2]) or left
        elseif what == "clear" then
            say_banner(`WAVE {w[2]} CLEARED`, 3)
            left = 0
        elseif what == "msg" then
            say_banner(table.concat(w, " ", 2), 3)
        elseif what == "got" then
            local names = { ammo_bullets = "BULLETS", ammo_shells = "SHELLS", ammo_cells = "CELLS",
                            medkit = "MEDKIT", health_orb = "HEALTH", chaingun = "THE CHAINGUN!",
                            ssg = "THE SUPER SHOTGUN!", chainsaw = "THE CHAINSAW!",
                            plasma = "THE plasma cannon!" }
            notice, notice_left = `PICKED UP {names[w[2]] or w[2]}`, 1.5
        elseif what == "dry" then
            dry_left = 1.0
        end
    end

    if not serving then
        core.event.on("core:net_message", function(ev)
            heard(ev.text :: string)
        end)
    end

    -- The left button is the trigger in this world, held for as long as it is
    -- down; the right one does nothing. Both claimed, so the engine neither
    -- digs, hits, builds nor uses with them.
    local function ask(what: string, player: number)
        if serving then
            trigger(player, what == "fire1")
        else
            core.net.send(0, what)
        end
    end

    core.event.on("core:input", function(ev)
        if ev.action == "mouse_left" then
            ev.cancel = true
            ask("fire1", ev.player)
        elseif ev.action == "mouse_left_up" then
            ask("fire0", ev.player)
        elseif ev.action == "mouse_right" then
            ev.cancel = true
        end
    end)

    -- Tracers as rows of small boxes, a PLASMA burst as a green ball of boxes, a
    -- gate as a red one as a demon comes through.
    core.render.pass("yafps_game:tracers", 100, function()
        for _, t in tracers do
            local dx, dy, dz = t.e[1] - t.o[1], t.e[2] - t.o[2], t.e[3] - t.o[3]
            local len = math.sqrt(dx * dx + dy * dy + dz * dz)
            if len > 0 then
                local d = 1.2
                while d < len do
                    local f = d / len
                    core.render.box(t.o[1] + dx * f, t.o[2] + dy * f, t.o[3] + dz * f,
                                    t.size, t.size, t.size, t.r, t.g, t.b, 255)
                    d += 0.9
                end
                if t.hit then
                    core.render.box(t.e[1], t.e[2], t.e[3], 0.18, 0.18, 0.18, 200, 20, 10, 255)
                end
            end
        end
        for _, b in bursts do
            if b.cut then
                -- A cut: red bits thrown up and out, falling.
                local u = 1 - b.left / 0.4
                for i = 0, 9 do
                    local a = i * 2.4
                    local r = 0.3 + u * (0.6 + (i % 3) * 0.3)
                    core.render.box(b.x + math.cos(a) * r, b.y + u * 0.8 - u * u * 1.6 + (i % 2) * 0.2,
                                    b.z + math.sin(a) * r, 0.12, 0.12, 0.12, 170, 10, 10, 255)
                end
                continue
            end
            local k = b.left / (if b.red then 0.5 elseif b.small then 0.45 else 0.6)
            local r = (1 - k) * (if b.red then 1.6 elseif b.small then 2.2 else 6) + 0.3
            for i = 0, 11 do
                local a = i * math.pi / 6
                for _, h in { -0.6, 0, 0.6 } do
                    local s = math.sqrt(1 - h * h)
                    core.render.box(b.x + math.cos(a) * r * s, b.y + (if b.red then 0.8 + h * r else h * r),
                                    b.z + math.sin(a) * r * s, if b.small then 0.2 else 0.25,
                                    if b.small then 0.2 else 0.25, if b.small then 0.2 else 0.25,
                                    if b.red then 255 elseif b.small then 210 else 120, if b.red then 60 else 255,
                                    if b.red then 20 elseif b.small then 60 else 90, 255)
                end
            end
        end
    end)

    local function weapon_line(): (string, boolean)
        local gun = short(hand)
        if gun == "pistol" then
            return "PISTOL", true
        elseif gun == "shotgun" then
            return `SHOTGUN   {ammo.shells}`, ammo.shells > 0
        elseif gun == "ssg" then
            return `SUPER SHOTGUN   {ammo.shells}`, ammo.shells >= 2
        elseif gun == "chaingun" then
            return `CHAINGUN   {ammo.bullets}`, ammo.bullets > 0
        elseif gun == "plasma" then
            return `plasma cannon   {ammo.cells}`, ammo.cells >= 40
        elseif gun == "chainsaw" then
            return `CHAINSAW   {saw}/{SAW_MAX}`, saw >= 1
        end
        return "", true
    end

    core.hud.pass("yafps_game:hud", 100, function()
        -- The crosshair: four ticks round a dot, green like modern arena shooters'.
        local c = { 120, 255, 120, 230 }
        core.hud.rect(0.5, 0.5, 0.004, 0.004, c[1], c[2], c[3], c[4])
        core.hud.rect(0.5 - 0.016 / core.hud.aspect(), 0.5, 0.012, 0.003, c[1], c[2], c[3], c[4])
        core.hud.rect(0.5 + 0.016 / core.hud.aspect(), 0.5, 0.012, 0.003, c[1], c[2], c[3], c[4])
        core.hud.rect(0.5, 0.484, 0.003, 0.012, c[1], c[2], c[3], c[4])
        core.hud.rect(0.5, 0.516, 0.003, 0.012, c[1], c[2], c[3], c[4])

        if core.hud.zoom then core.hud.zoom(0.97, 0.95, core.hud.scale()) end
        local line, ok = weapon_line()
        if line ~= "" then
            local r, g, b = 223, 244, 255
            if not ok or dry_left > 0 then
                r, g, b = 255, 70, 50
            end
            if line == "PISTOL" then
                -- Never empty: an infinity after its name, in squares (the
                -- font has none), so "B" below is not read as its ammo.
                local py = 0.045 * 0.17
                local px = py / math.max(core.hud.aspect(), 0.1)
                local INF = { ".##...##.", "#..#.#..#", "#...#...#", "#..#.#..#", ".##...##." }
                local x0 = 0.97 - 9 * px
                for row, cells in INF do
                    for col = 1, #cells do
                        if string.sub(cells, col, col) == "#" then
                            core.hud.rect(x0 + (col - 0.5) * px, 0.9 + (row - 3) * py, px, py, r, g, b, 255)
                        end
                    end
                end
                core.hud.text(x0 - 3 * px, 0.9, line, 0.045, 2, r, g, b, 255)
            else
                core.hud.text(0.97, 0.9, line, 0.045, 2, r, g, b, 255)
            end
        end
        core.hud.text(0.97, 0.95, `B {ammo.bullets}   S {ammo.shells}   C {ammo.cells}   SAW {saw}`, 0.028, 2,
                      180, 190, 200, 220)
        -- The next use of the chainsaw's coming back, a bar under the weapon line.
        if short(hand) == "chainsaw" and saw < SAW_MAX then
            local w = 0.16
            local x = 0.97 - w / core.hud.aspect() / 2
            core.hud.rect(x, 0.925, w, 0.006, 60, 60, 60, 200)
            core.hud.rect(x - w * (1 - saw_part) / core.hud.aspect() / 2, 0.925, w * saw_part, 0.006,
                          255, 150, 40, 230)
        end

        if core.hud.zoom then core.hud.zoom(0.5, 0.05, core.hud.scale()) end
        if wave > 0 then
            local what = if left > 0 then `WAVE {wave}   DEMONS {left}` elseif left == 0 then `WAVE {wave}   CLEAR` else `WAVE {wave}`
            core.hud.text(0.5, 0.05, what, 0.035, 1, 255, 120, 60, 255)
        end
        if core.hud.zoom then core.hud.zoom(0.97, 0.05, core.hud.scale()) end
        core.hud.text(0.97, 0.05, `KILLS {kills}`, 0.035, 2, 255, 120, 60, 255)

        if core.hud.zoom then core.hud.zoom(0.5, 0.3, core.hud.scale()) end
        if banner_left > 0 then
            core.hud.text(0.5, 0.3, banner, 0.07, 1, 255, 70, 30, math.floor(255 * math.min(1, banner_left * 2)))
        end
        if core.hud.zoom then core.hud.zoom(0.5, 0.62, core.hud.scale()) end
        if notice_left > 0 then
            core.hud.text(0.5, 0.62, notice, 0.03, 1, 255, 230, 120, math.floor(255 * math.min(1, notice_left * 2)))
        end
    end)

    function client_step(dt: number)
        for i = #tracers, 1, -1 do
            tracers[i].left -= dt
            if tracers[i].left <= 0 then
                table.remove(tracers, i)
            end
        end
        for i = #bursts, 1, -1 do
            bursts[i].left -= dt
            if bursts[i].left <= 0 then
                table.remove(bursts, i)
            end
        end
        banner_left -= dt
        notice_left -= dt
        dry_left -= dt
        if saw < SAW_MAX then
            saw_part = math.min(1, saw_part + dt / SAW_EVERY)   -- the server's word comes with each use back
        end

        -- A gun brought up when it comes into the hand.
        local now = core.held_item(1)   -- this machine's own player
        if now ~= hand then
            hand = now
            if string.find(hand, "^yafps_game:") then
                core.arms_clip(`raise_{short(hand)}`)
            end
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
