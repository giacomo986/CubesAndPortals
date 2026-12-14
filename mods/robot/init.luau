--!strict
-- robot: what a player looks like here. Made for this project in Blender and
-- split from its .glb into .gltf + .bin; its clips (idle, walk, run, jump_loop,
-- swim, fly, mine, dig, chop, drive_*, ...) are played by the client by name.
core.player_model(core.register_model("robot:robot", "robot.gltf"))
-- The extras a player may pick to wear (tools/make_wear_cubes.py): the
-- client draws "<player model>_<extra>" on their skeleton in their colours.
for _, extra in {"cap", "tophat", "headphones", "scarf", "bowtie", "medal",
                  -- and who a player may be instead (tools/make_species.py): the
                  -- client draws "<player model>_<species>", its arms and styles.
                  "human", "human_arms", "human_short", "human_long", "human_beard", "human_beard_bare",   -- _bare: under a helmet
                  "woman", "woman_arms", "woman_ponytail", "woman_long", "woman_bob",
                  "mole", "mole_arms", "mole_lamp", "mole_goggles", "mole_glasses",
                  "frog", "frog_arms", "frog_hat", "frog_crown", "frog_lily",
                  -- the knight from Meshy (tools/make_knight_meshy.py), with no styles
                  "knight", "knight_arms",
                  -- the extras refitted to each species, worn instead of the robot's
                  "human_cap", "human_tophat", "human_headphones", "human_scarf", "human_bowtie", "human_medal",
                  "woman_cap", "woman_tophat", "woman_headphones", "woman_scarf", "woman_bowtie", "woman_medal",
                  "mole_cap", "mole_tophat", "mole_headphones", "mole_scarf", "mole_bowtie", "mole_medal",
                  "frog_cap", "frog_tophat", "frog_headphones", "frog_scarf", "frog_bowtie", "frog_medal"} do
    core.register_model("robot:robot_" .. extra, "robot_" .. extra .. ".gltf")
end
-- Without the flight pack it had on its back: that is mods/jetpack now, worn
-- in the back square of the bag. Its flame bone "jet_flame" is still here and
-- still posed by the clips, which is what the pack's flames hang on.

-- 1.8 tall like the body's box, and its visor is at 1.5: that is where the
-- camera is in first person, and what reach is measured from.
core.eye_height(1.5)

-- And the arms seen in first person: the player model's name plus "_arms" is
-- what the client looks for. Holding a pick, a shovel or an axe shows it.
core.register_model("robot:robot_arms", "robot_arms.gltf")

-- And the faces each of them pulls (tools/make_faces.py): the client wears
-- "<body>_eyes_<look>" and "<body>_mouth_<look>" over the head while a look
-- lasts -- blinking, hurt, asleep, talking. The knight's visor is down.
local looks = { "shut", "hurt", "scared", "sad", "angry", "happy" }
local function faces(body: string, eyes: { string }, mouths: { string })
    for _, look in looks do core.register_model(`robot:{body}_eyes_{look}`, `{body}_eyes_{look}.gltf`) end
    for _, look in eyes do core.register_model(`robot:{body}_eyes_{look}`, `{body}_eyes_{look}.gltf`) end
    for _, look in mouths do core.register_model(`robot:{body}_mouth_{look}`, `{body}_mouth_{look}.gltf`) end
end
faces("robot", {}, { "open" })
faces("robot_human", { "left", "right" }, { "open", "hurt", "sad", "angry", "happy" })
faces("robot_woman", { "left", "right" }, { "open", "hurt", "sad", "angry", "happy" })
faces("robot_mole", { "left", "right" }, { "open", "hurt", "sad" })
faces("robot_frog", { "left", "right" }, { "open", "hurt", "sad", "happy" })
