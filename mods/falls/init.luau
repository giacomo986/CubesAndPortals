--!strict
-- falls: boots that make a fall cost nothing, from any height.
--
-- A fall costs a point of health a node past the third (the engine's,
-- src/core/physics/fall.h). Worn on the feet these take it all; they give
-- nothing else, neither armour nor wear, and the gravity boots go in the same
-- square: it is one or the other.
--
-- A world made of jumps links this mod and has its players come in them:
--
--   core.event.on("core:world_ready", function()
--       pcall(core.event.emit, "falls:shod", {})
--   end)
--
-- Taken off, they are off: nobody is given them twice in one visit, nor over
-- what they wear. `off` in the rule `fall_damage` (/rule) and no fall costs anything in this world.

core.register_item("falls:boots", 1, "", 0, 1.0, "", 0, "feet")
core.register_model("falls:boots", "boots.gltf")
for _, who in { "human", "woman", "mole", "frog" } do
    core.register_model(`falls:boots_{who}`, `boots_{who}.gltf`)
end
core.register_model("falls:boots_held", "boots_held.gltf")

core.event.on("core:world_ready", function()
    pcall(core.event.emit, "rules:declare", { name = "fall_damage", default = "on",
        what = "Falls hurt", survival = false })
    if core.item_id("armor:iron_boots") ~= 0 and core.item_id("animals:feather") ~= 0 and core.item_id("animals:wool") ~= 0 then
        core.recipe_shaped("falls:boots", 1,
            "animals:feather armor:iron_boots animals:feather",
            "animals:wool    -                animals:wool")
    end
end)

local shod = false   -- whether who comes here comes in them
core.event.define("falls:shod", { fields = {}, cancellable = false })
core.event.on("falls:shod", function()
    shod = true
end)

local seen: { [number]: boolean } = {}
core.event.on("core:tick", function()
    local free = core.rule("fall_damage") == "off"
    local here: { [number]: boolean } = {}
    for _, p in core.players() do
        if core.player_pos(p) == nil then   -- a body comes a moment after its player
            continue
        end
        here[p] = true
        if shod and not seen[p] then
            core.wear_item(p, "falls:boots")
        end
        if free or core.worn_item(p, "feet") == "falls:boots" then
            core.no_fall(p, 0.5)
        end
    end
    seen = here
end)
