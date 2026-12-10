--!strict
-- parts: what machines are made of, made first.
--
-- A machine is not three ingots in a row: it is plates and gears, a valve to
-- let its liquid in and out, a gauge to read it by, a coil to heat it. Each a
-- step of its own on the crafting table, each from the metal of its tier:
--
--   PLATE (iron, copper)  two ingots, one on the other: one plate.
--   IRON GEAR             four iron ingots round an iron plate: two gears.
--   COPPER COIL           four copper ingots round nothing: one coil.
--   VALVE                 an iron gear on two copper plates and an iron
--                         ingot: one valve.
--   GAUGE                 glass over cinnabar over a copper plate: one gauge.
--
-- What asks for them: mods/oil (pump, drill pipe, duct, tank, refinery) and
-- mods/jetpack. Their numbers are in docs/PROGRESSION.md. Pictures and held
-- models by tools/make_parts.py.

local I, C = "furnace:iron_ingot", "furnace:copper_ingot"

local ITEMS = { "iron_plate", "copper_plate", "iron_gear", "copper_coil", "valve", "gauge" }
for _, n in ITEMS do
    core.register_item(`parts:{n}`, 64, "", 0, 1.0, "")
    core.register_model(`parts:{n}_held`, `{n}_held.gltf`)
end

core.recipe_shaped("parts:iron_plate", 1, I, I)
core.recipe_shaped("parts:copper_plate", 1, C, C)
core.recipe_shaped("parts:iron_gear", 2,
    `- {I} -`,
    `{I} parts:iron_plate {I}`,
    `- {I} -`)
core.recipe_shaped("parts:copper_coil", 1,
    `- {C} -`,
    `{C} - {C}`,
    `- {C} -`)
core.recipe_shaped("parts:valve", 1,
    "- parts:iron_gear -",
    `parts:copper_plate {I} parts:copper_plate`)
core.recipe_shaped("parts:gauge", 1,
    "core:glass",
    "ore:cinnabar",
    "parts:copper_plate")
