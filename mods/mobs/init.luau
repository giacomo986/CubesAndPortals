--!strict
-- mobs: the creatures. Made in assets/blender/mobs.blend and exported by
-- tools/export_mob_models.py.
--
-- Both stand on the robot's skeleton -- the same bones, 1.8 tall, facing the
-- way it faces -- so the clips the client picks for any body by name play on
-- them too: idle, walk, run, jump_loop, swim, swim_idle. And each has the one
-- it fights with, played while it swings or draws:
--
--   zombie    arms held out in every clip; "attack" swings both down.
--   runner    the zombie's body, greyer, in a shirt of old blood: "run" and "lunge" its own.
--   skeleton  a bow in the left hand and an arrow that shows only while it is
--             drawn; "shoot" draws, looses and nocks the next one.
--
-- What they do is the engine's (core/ecs/mob.h): they come out in the dark
-- near players, go for the nearest within 16 nodes, burn under the open sky by
-- day, and go away when nobody is near. This file says only what each kind is.
local ZOMBIE   = core.register_model("mobs:zombie", "zombie.gltf")
local RUNNER   = core.register_model("mobs:runner", "runner.gltf")
local SKELETON = core.register_model("mobs:skeleton", "skeleton.gltf")
local ARROW    = core.register_model("mobs:arrow", "arrow.gltf")

-- What they leave, the proof a night was fought. Bones are used: bone meal
-- (mods/farm), white dye (mods/colors), taming a dog (mods/pets); flesh is a
-- villager's trade (mods/villagers).
core.register_item("mobs:flesh", 64, "", 0, 1.0, "")
core.register_item("mobs:bone", 64, "", 0, 1.0, "")

-- Slower than a walking player (4.8), so a player who sees one coming can
-- leave; three a blow, once a second, against a player's twenty.
core.register_mob("mobs:zombie", ZOMBIE, 20, 2.2, "melee", 3, 1.6, 1.0, "mobs:flesh", 1)
core.mob_climbs("mobs:zombie", 6)   -- up a wall after you, when you stand above it

-- The runner (tools/make_runner_model.py): faster than a walking player, up
-- walls as high as a zombie's and off the ground at you from seven away, for a
-- blow a third harder (4). Fewer points than a zombie, the price of it.
core.register_mob("mobs:runner", RUNNER, 12, 5.8, "melee", 4, 1.6, 1.0, "mobs:flesh", 1)
core.mob_climbs("mobs:runner", 6)
core.mob_lunge("mobs:runner", 7)
core.mob_voice("mobs:runner", "mobs:zombie")
-- Rare, and not the same every night: at each dusk a new share of what comes
-- out in the dark, from none to 8 in 100.
core.mob_share("mobs:runner", 0.04)
local last_time = core.time_of_day()
core.event.on("core:tick", function()
    local t = core.time_of_day()
    if last_time < 0.75 and t >= 0.75 then
        core.mob_share("mobs:runner", math.random(0, 8) / 100)
    end
    last_time = t
end)

-- Keeps six to twelve nodes away and shoots every two seconds from up to
-- fifteen, while it can see who it is shooting at.
core.register_mob("mobs:skeleton", SKELETON, 16, 2.4, "archer", 3, 15.0, 2.0, "mobs:bone", 2, ARROW)

-- A server started with --mobs puts that many zombies round the spawn.
core.mob_model(ZOMBIE)

-- The further from the world's spawn, the harder the night. Every second the
-- fighters near each player that were not seen before are looked at once:
-- each 300 blocks out is a ring, and a ring adds a tenth to a creature's
-- health (up to 1.8 times) and strikes 6% more often (up to 1 / 0.65). The
-- health is the world's difficulty's too: easy 0.75, hard 1.25 (the engine
-- already scales their blows). Only these kinds by name -- the sandbox's and
-- mods/deep's lurker -- so a game's own creatures are left as they were made.
-- How much stronger one is goes out as mobs:far {id, m}, for mods/enchant's
-- experience for the kill.
local BASE_HP: { [string]: number } = {
    ["mobs:zombie"] = 20, ["mobs:runner"] = 12, ["mobs:skeleton"] = 16, ["deep:lurker"] = 14,
}
local RING = 300
local HARDER: { [string]: number } = { easy = 0.75, normal = 1.0, hard = 1.25 }
core.event.define("mobs:far", { fields = { id = "number", m = "number" }, cancellable = false })

local seen: { [number]: boolean } = {}
local every = 0
core.event.on("core:tick", function(ev)
    every += ev.dt
    if every < 1 then
        return
    end
    every = 0
    local sx, _, sz = core.world_spawn()
    if sx == nil then
        return
    end
    local here: { [number]: boolean } = {}
    for _, p in core.players() do
        local px, py, pz = core.player_pos(p)
        if px then
            for _, id in core.mob_ids(px, py, pz, 64) do
                here[id] = true
                local base = BASE_HP[core.mob_kind(id)]
                if not seen[id] and base then
                    local x, _, z = core.mob_pos(id)
                    if x then
                        local ring = math.floor(math.sqrt((x - sx) ^ 2 + (z - (sz :: number)) ^ 2) / RING)
                        local m = math.min(1 + 0.1 * ring, 1.8)
                        local hp = math.floor(base * m * (HARDER[core.difficulty()] or 1) + 0.5)
                        if hp ~= base then
                            core.mob_health(id, hp)
                        end
                        if ring > 0 then
                            core.mob_blow_every(id, math.max(0.65, 1 / (1 + 0.06 * ring)))
                            core.event.emit("mobs:far", { id = id, m = m })
                        end
                    end
                end
                seen[id] = true
            end
        end
    end
    -- Forget the dead and the gone. One only walked away from is kept while
    -- it lives: met again it is the same creature, and setting its health
    -- again would heal it.
    for id in seen do
        if not here[id] and core.mob_life(id) == nil then
            seen[id] = nil
        end
    end
end)

-- What each item looks like in a hand: its own model, drawn in the palm
-- (tools/make_held_models.py).
for _, n in { "bone", "flesh" } do
    core.register_model(`mobs:{n}_held`, `{n}_held.gltf`)
end

-- Each one's statuette, which puts it where it is used (mods/statuettes).
for _, k in { "zombie", "runner", "skeleton" } do
    core.register_item(`mobs:statuette_{k}`, 16)
    core.register_model(`mobs:statuette_{k}_held`, `statuette_{k}_held.gltf`)
end
