--!strict
-- enchant: The classic block game's experience and enchanting table, cut down.
--
-- Experience comes from ore dug (copper a half, coal and iron 1, cinnabar and
-- gold 2, lapis 3, diamond and ruby 5), from creatures killed (3, more for
-- the stronger ones far from the spawn: mods/mobs tells how much stronger, as
-- mobs:far) and from smelting, and fills levels as the classic block game's
-- does: 7 points for the first, two more for each after. A green bar with the
-- level over it sits above the hunger row.
--
-- The table -- a book over two diamonds and an obsidian, on three obsidian --
-- right clicked offers I, II or III, each with a clue of what it gives. Level
-- L costs L lapis and L levels of experience and draws, for what is in the hand (core.enchant_held), one kind
-- that fits it at level L (or one less, three times in ten) and, one time in
-- five a level, a second one: Efficiency (a tool digs 1 + 0.5 a level faster)
-- on picks, shovels and axes, Sharpness (a point harder a level) on swords,
-- Protection (a point of armour a level, worn) on armour, Unbreaking (wears
-- one use in level + 1) on anything that is one thing. A thing keeps every
-- kind it has; a draw never lowers one. Gold is the magic metal: a gold tool
-- or piece of armour always gets level L and twice the chance of a second
-- kind. Smelting's experience comes from mods/furnace, as the event furnace:xp.
--
-- And the table mends: its Repair button gives back all the wear of what is
-- in the hand for a level of experience per quarter of its durability (at
-- least 1), no lapis.
--
-- The server keeps the points, by name across a restart (the mod's storage),
-- and tells the player's machine, which draws the bar.
local side    = core.side()
local serving = side ~= "client"
local drawing = side ~= "server"

local function needed(level: number): number
    if level < 16 then
        return 2 * level + 7
    elseif level < 31 then
        return 5 * level - 38
    end
    return 9 * level - 158
end

local function level_of(points: number): (number, number)
    local level = 0
    while points >= needed(level) do
        points -= needed(level)
        level += 1
    end
    return level, points / needed(level)
end

local shown = 0   -- the points the bar on this machine shows

if serving then
    core.net.open()

    local TABLE = core.register_node("enchant:table", 60, 30, 50, true, 7, "", 1, 5.0, "stone")
    -- The table is made where its parts are (the sandbox, the Inferno); the
    -- track world loads this mod for the bar alone, without them. Once
    -- every mod has loaded, as this one depends on none of them.
    core.event.on("core:world_ready", function()
        for _, part in { "cane:book", "ore:diamond", "infernoportal:obsidian" } do
            if core.item_id(part) == 0 and core.node_id(part) == 0 then
                return
            end
        end
        core.recipe_shaped("enchant:table", 1,
            "-                      cane:book              -",
            "ore:diamond            infernoportal:obsidian  ore:diamond",
            "infernoportal:obsidian  infernoportal:obsidian  infernoportal:obsidian")
    end)

    -- Enchanted tools were items of their own until a stack could carry an
    -- enchantment; a bag saved then gets the plain tool back.
    for _, t in { "pick", "shovel", "axe", "sword", "iron_pick" } do
        local plain = if t == "iron_pick" then "furnace:iron_pick" else `tools:{t}`
        core.item_alias(`enchant:{t}`, plain)
    end

    local points: { [number]: number } = {}

    local function key(p: number): string
        return "xp:" .. core.player_name(p)
    end
    local function tell(p: number)
        core.shared_storage_set(key(p), tostring(points[p]))
        if drawing then
            shown = points[p]
        else
            core.net.send(p, tostring(points[p]))
        end
    end
    local function xp(p: number): number
        if points[p] == nil then
            points[p] = tonumber(core.shared_storage_get(key(p))) or 0
            tell(p)
        end
        return points[p]
    end
    local function gain(p: number, n: number)
        points[p] = xp(p) + n
        tell(p)
    end

    -- Read again on every arrival: the points are kept once for every room
    -- (core.shared_storage_*), and what this room remembers of somebody who
    -- went to the Inferno and back is what they had when they left.
    local seen: { [number]: boolean } = {}
    core.event.on("core:tick", function(_)
        local here: { [number]: boolean } = {}
        for _, p in core.players() do
            here[p] = true
            if not seen[p] then
                seen[p] = true
                xp(p)
            end
        end
        for p in seen do
            if not here[p] then
                seen[p], points[p] = nil, nil
            end
        end
    end)

    -- Points are kept as a number with a fraction, so copper's half adds up.
    local ORE_XP: { [string]: number } = {
        ["ore:coal_ore"] = 1, ["ore:copper_ore"] = 0.5, ["ore:iron"] = 1, ["ore:gold"] = 2,
        ["ore:cinnabar_ore"] = 2, ["ore:lapis_ore"] = 3, ["ore:diamond_ore"] = 5, ["ore:ruby_ore"] = 5,
    }
    core.event.on("core:broken", function(ev)
        local n = ORE_XP[core.node_name(ev.id)]
        if n and ev.player > 0 then
            gain(ev.player, n)
        end
    end)
    -- How much stronger mods/mobs made a creature far from the spawn (mobs:far),
    -- by id, until it dies or is gone: a kill is worth 3 times that.
    local far: { [number]: number } = {}
    core.event.on("core:hit", function(ev)
        if ev.killed then
            gain(ev.player, math.floor(3 * (far[ev.target] or 1) + 0.5))
            far[ev.target] = nil
        end
    end)
    local swept = 0
    core.event.on("core:tick", function(ev)
        swept += ev.dt
        if swept < 10 then
            return
        end
        swept = 0
        for id in far do
            if core.mob_life(id) == nil then
                far[id] = nil
            end
        end
    end)

    -- The table: three prices, and what they buy drawn by lot -- a lot drawn
    -- ahead, from a seed of the player's own, so the panel can show a clue of
    -- it (the main kind and level, as the classic block game's does) and the clue is what
    -- they get. The seed moves on only when something is enchanted.
    local KINDS = { "Efficiency", "Sharpness", "Unbreaking", "Protection" }
    local ROMAN = { "I", "II", "III" }

    -- Which kinds go on a thing, by its name: Efficiency on what digs,
    -- Sharpness on a sword, Protection on armour, Unbreaking on anything.
    local function kinds_for(item: string): { number }
        local out = { 3 }
        if string.find(item, "pick") or string.find(item, "shovel") or string.find(item, "axe") then
            table.insert(out, 1)
        end
        if string.find(item, "sword") then
            table.insert(out, 2)
        end
        if string.sub(item, 1, 6) == "armor:" then
            table.insert(out, 4)
        end
        return out
    end

    local function level_in(byte: number, kind: number): number
        return (byte // (4 ^ (kind - 1))) % 4
    end

    -- A small generator of our own (xorshift), so a draw is the same draw on
    -- the panel and on the click.
    local function rng(seed: number): () -> number
        local x = seed % 4294967296
        if x == 0 then
            x = 2463534242
        end
        local function step(): number
            x = bit32.bxor(x, bit32.lshift(x, 13))
            x = bit32.bxor(x, bit32.rshift(x, 17))
            x = bit32.bxor(x, bit32.lshift(x, 5))
            return x / 4294967296
        end
        -- Seeds a level apart are close together, and xorshift's first few
        -- numbers from close seeds are close too: every clue came out the same.
        for _ = 1, 8 do
            step()
        end
        return step
    end

    local function seed_of(p: number): number
        local kept = tonumber(core.shared_storage_get("seed:" .. core.player_name(p)))
        if kept then
            return kept
        end
        local fresh = math.random(1, 2147483646)
        core.shared_storage_set("seed:" .. core.player_name(p), tostring(fresh))
        return fresh
    end

    -- Gold, the magic metal: mods/furnace's gold tools and mods/armor's gold pieces.
    local function golden(item: string): boolean
        return string.find(item, "^furnace:gold_") ~= nil or string.find(item, "^armor:gold_") ~= nil
    end

    -- What level L gives this thing: one kind that fits at L (or one less, 3
    -- times in 10) and, 2 in 10 a level, a second at a random level. Gold
    -- always gets L, and the second 4 in 10 a level.
    local function draw(seed: number, level: number, item: string): ({ [number]: number }, number)
        local r = rng(seed * 7 + level * 1013 + #item * 31)
        local fits = kinds_for(item)
        local gold = golden(item)
        local picks: { [number]: number } = {}
        local main = fits[math.floor(r() * #fits) + 1]
        local roll = r()   -- drawn for gold too, so the rest of the draw is the same
        picks[main] = if gold or roll < 0.7 then level else math.max(1, level - 1)
        if #fits > 1 and r() < (if gold then 0.4 else 0.2) * level then
            local other = fits[math.floor(r() * #fits) + 1]
            if other ~= main then
                picks[other] = math.floor(r() * level) + 1
            end
        end
        return picks, main
    end

    -- How many uses a thing has when new, for the ones this world ships
    -- (mods/tools, mods/furnace, mods/armor): the engine does not say. Kept by
    -- hand beside those numbers; anything else costs a level a hundred uses.
    local LASTS: { [string]: number } = {
        ["tools:pick"] = 131, ["tools:shovel"] = 131, ["tools:axe"] = 131, ["tools:sword"] = 131,
        ["tools:stone_hoe"] = 131, ["infernoportal:lighter"] = 64,
    }
    for _, k in { "pick", "axe", "shovel", "sword" } do
        LASTS[`tools:wood_{k}`] = 59
    end
    local METALS: { [string]: number } = { copper = 190, iron = 250, gold = 64, diamond = 1561 }
    for metal, n in METALS do
        for _, k in { "pick", "axe", "shovel", "sword", "hoe" } do
            LASTS[`furnace:{metal}_{k}`] = n
        end
    end
    local ARMOUR: { [string]: number } = { wood = 5, copper = 10, gold = 14, iron = 15, diamond = 33 }
    for mat, n in ARMOUR do
        for i, piece in { "helmet", "chestplate", "leggings", "boots" } do
            LASTS[`armor:{mat}_{piece}`] = ({ 11, 16, 15, 13 })[i] * n
        end
    end

    -- What mending the hand costs: a level a quarter of its durability, at
    -- least 1; 0 when it has nothing to mend.
    local function repair_cost(p: number, item: string): (number, number)
        local spent = core.repair_held(p, 0)   -- 0 mends nothing and says what was spent
        if item == "" or spent <= 0 then
            return 0, 0
        end
        local whole = LASTS[item]
        local cost = if whole then math.ceil(spent * 4 / whole) else math.ceil(spent / 100)
        return math.max(1, cost), spent
    end

    -- Takes `l` levels off the top: what is left is that many fewer.
    local function spend_levels(p: number, have: number, l: number)
        local total = 0
        for n = 0, have - l - 1 do
            total += needed(n)
        end
        points[p] = total
        tell(p)
    end

    local function panel_of(p: number): string
        return `enchant:choose{p}`
    end

    -- Built for the one who opened it, with what their hand would get.
    local function show(p: number)
        local name = panel_of(p)
        local item = core.held_item(p)
        local seed = seed_of(p)
        core.ui_define(name, 9.0, 6.9)
        core.ui_label(name, 0.4, 0.3, "Level L costs L lapis and L levels")
        core.ui_label(name, 0.4, 0.9, if item == "" then "Hold what you want enchanted"
                                      else "A clue of what each gives:")
        for level = 1, 3 do
            local text = `Enchant {ROMAN[level]}`
            if item ~= "" then
                local picks, main = draw(seed, level, item)
                text = `{ROMAN[level]}: {KINDS[main]} {ROMAN[picks[main]]}?`
            end
            core.ui_button(name, tostring(level), 0.4, 1.6 + (level - 1) * 1.1, 8.2, 0.9, text)
        end
        local cost = repair_cost(p, item)
        core.ui_button(name, "repair", 0.4, 4.7, 8.2, 0.9,
            if cost > 0 then `Repair: {cost} level{if cost > 1 then "s" else ""}` else "Repair: nothing to mend")
        core.ui_button(name, "close", 0.4, 5.8, 8.2, 0.9, "close")
        core.ui_show(name, true, p)
    end

    core.event.on("core:used", function(ev)
        if ev.id ~= TABLE then
            return
        end
        ev.cancel = true
        show(ev.player)
    end)

    core.event.on("core:ui_click", function(ev)
        local p = ev.player
        if ev.panel ~= panel_of(p) then
            return
        end
        if ev.id == "close" or ev.id == "core:esc" then
            core.ui_show(ev.panel, false, p)
            return
        end
        if ev.id == "repair" then
            local item = core.held_item(p)
            local cost, spent = repair_cost(p, item)
            if cost == 0 then
                core.notice(p, "Nothing to mend")
                return
            end
            local have = level_of(xp(p))
            if have < cost then
                core.notice(p, `It takes {cost} level{if cost > 1 then "s" else ""} of experience`)
                return
            end
            core.repair_held(p, spent)
            spend_levels(p, have, cost)
            core.ui_show(ev.panel, false, p)
            core.notice(p, "Mended")
            return
        end
        local l = tonumber(ev.id)
        if l == nil then
            return
        end
        local item = core.held_item(p)
        local now = core.held_enchant(p)
        if item == "" or now < 0 then
            core.notice(p, "Hold what you want enchanted")
            return
        end
        local have = level_of(xp(p))
        if have < l then
            core.notice(p, `It takes {l} level{if l > 1 then "s" else ""} of experience`)
            return
        end

        -- Nothing goes down: a kind already higher stays as it is.
        local picks = draw(seed_of(p), l, item)
        local gained = {}
        for kind, lv in picks do
            if lv > level_in(now, kind) then
                table.insert(gained, { kind, lv })
            end
        end
        if #gained == 0 then
            core.notice(p, "That gives nothing it does not have; nothing spent")
            return
        end

        local lapis = core.take_item(p, "ore:lapis", l)
        if lapis < l then
            core.give_item(p, "ore:lapis", lapis)
            core.notice(p, `It takes {l} lapis`)
            return
        end
        local said = {}
        for _, g in gained do
            if core.enchant_held(p, g[2], g[1]) < 0 then
                core.give_item(p, "ore:lapis", lapis)
                core.notice(p, "Only one thing at a time can be enchanted")
                return
            end
            table.insert(said, `{KINDS[g[1]]} {ROMAN[g[2]]}`)
        end
        -- Spend the levels from the top: what is left is that many fewer.
        spend_levels(p, have, l)
        -- And the next draws are new ones.
        core.shared_storage_set("seed:" .. core.player_name(p), tostring(math.floor(rng(seed_of(p))() * 2147483646) + 1))
        core.ui_show(ev.panel, false, p)
        core.notice(p, table.concat(said, ", "))
    end)

    -- Smelting's experience, which mods/furnace keeps in the furnace until
    -- somebody opens it (The classic block game gives it on taking the result out).
    -- Heard once every mod has loaded (this one may load before
    -- mods/furnace); pcall: a world without it has no such event.
    core.event.on("core:world_ready", function()
        pcall(function()
            core.event.on("furnace:xp", function(ev)
                gain(ev.player, ev.points)
            end)
        end)
        pcall(function()
            core.event.on("mobs:far", function(ev)
                far[ev.id] = ev.m
            end)
        end)
    end)
end

if drawing then
    core.event.on("core:net_message", function(ev)
        shown = tonumber(ev.text) or shown
    end)

    -- The engine's measures (client/ui/hud.cpp), as mods/hunger reads them:
    -- one bar above the hunger row, the width of the hotbar.
    -- Grown with the interface's size (core.hud.scale), as the engine's are;
    -- the margin under the bar is not.
    local function bars(): (number, number, number, number)
        local k = core.hud.scale()
        local SLOT, PAD = 0.075 * k, 0.0075 * k
        local WIDE = 9 * SLOT + 8 * PAD
        local TALL = SLOT * 0.22
        local HEALTH_TOP = 1 - SLOT - 0.02 - PAD * 2 - TALL
        return WIDE, TALL, PAD, HEALTH_TOP - 3 * (TALL * 2) + TALL * 0.5
    end
    core.hud.pass("enchant:xp", 50, function()
        local aspect = core.hud.aspect()
        local WIDE, TALL, PAD, Y = bars()
        -- Beside the engine's bars, and hidden with them (a chess game).
        if aspect <= 0 or not core.engine_hud_on() then
            return
        end
        local level, part = level_of(shown)
        local w = WIDE / aspect   -- in widths
        core.hud.rect(0.5, Y, WIDE + PAD * 2, TALL * 0.6 + PAD, 20, 20, 24, 150)
        core.hud.rect(0.5, Y, WIDE, TALL * 0.6, 30, 50, 30, 255)
        -- Nobody's line over it, nor over the level written on it.
        if core.hud.bar then core.hud.bar(Y - TALL * 0.9 - (if level > 0 then 0.014 else 0)) end
        if part > 0 then
            local fill = WIDE * part
            core.hud.rect(0.5 - w / 2 + (fill / aspect) / 2, Y, fill, TALL * 0.6, 110, 220, 70, 255)
        end
        if level > 0 then
            core.hud.text(0.5, Y - TALL * 0.9, tostring(level), 0.028, 1, 140, 255, 90, 255)
        end
    end)
end
