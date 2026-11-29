--!strict
-- Every item there is, in a chest of its own over the bag, and a drag is a
-- stack of it.
--
-- The list is not written down anywhere in this mod: it is walked off the item
-- table with core.item_count and core.item_name, so a mod added tomorrow is in
-- it tomorrow and an item whose mod went away is not in it at all (item_name
-- answers empty for an orphan). That is the whole reason those two calls exist.
--
-- How to see it: press C, or right click the green box by the spawn; E or ESC
-- shuts it. It is a double chest, six rows of nine, CARRIED (core.container_show
-- below kCarriedBelow, one per player, x the player and z the box's id so it
-- takes the box's roles): its squares are "source" ones, so a drag out takes a
-- copy and the square keeps it, and what is put back is gone; one square more,
-- "trash", is a bin beside the grid for anything dropped on it. The wheel turns
-- the rows, and a scrollbar says where they are; the search box left of the
-- grid (or /creative <text>) keeps only the items whose names hold the text,
-- and the tabs under it only one sort (core.item_kind), "All" every one.
--
-- `side = both`, for the keys: a key reaches only the player's machine
-- (core:input), so that half asks the server over the mod's channel. A process
-- that is its own server does it at once.

local side    = core.side()
local serving = side ~= "client"

-- Filled in by the server half.
local open_for: (number) -> () = function(_) end
local turn: (number, number) -> () = function(_, _) end

if serving then
    core.net.open()

    local BOX = core.register_node("creative:box", 90, 190, 110, true, 4)

    local BX, BY, BZ = 42, 20, 47   -- beside the chest, on the plaza
    local Y    = -1073741824         -- kCarriedBelow: a carried container's row
    local COLS = 9
    local SHOW = COLS * 6            -- six rows, and one square more: the bin
    do
        local roles = {}
        for _ = 1, SHOW do
            table.insert(roles, "source")
        end
        table.insert(roles, "trash")
        core.container_roles(BOX, table.concat(roles, " "))
    end

    -- Every item a player could be handed, by id, in the order the engine minted
    -- them: the engine's own blocks first, then each mod's, which is the order
    -- somebody reading the list would guess.
    local items: { number } = {}

    -- The tabs: "All", then each sort some item is (core.item_kind), in this
    -- order. Labels in English, translated where they are drawn.
    local SORTS = {
        { kind = "block", label = "Blocks" },
        { kind = "tool", label = "Tools" },
        { kind = "weapon", label = "Weapons" },
        { kind = "wear", label = "Wearables" },
        { kind = "item", label = "Other items" },
    }
    local kinds: { string } = { "" }   -- per tab; "" is every sort
    local labels = "All"
    local kind_of: { [number]: string } = {}

    -- Each player's own: what they searched for, how far down they turned, and
    -- what their squares hold now (to be taken out before the next rows go in).
    local query: { [number]: string } = {}
    local row: { [number]: number } = {}
    local held: { [number]: { number } } = {}
    local tab: { [number]: number } = {}

    local function shown(player: number): { number }
        local q = string.lower(query[player] or "")
        local want = kinds[tab[player] or 1] or ""
        local out = {}
        for _, id in items do
            if (want == "" or kind_of[id] == want)
                and (q == "" or string.find(string.lower(core.item_name(id)), q, 1, true)) then
                table.insert(out, id)
            end
        end
        return out
    end

    -- The rows from `row` on, into the player's squares.
    local function fill(player: number)
        local list = shown(player)
        local last = math.max(0, (#list - SHOW + COLS - 1) // COLS)
        local r = math.clamp(row[player] or 0, 0, last)
        row[player] = r

        for _, id in held[player] or {} do
            core.container_take(player, Y, BOX, id, 9999, "source")
        end
        local now = {}
        -- Until the squares are full rather than SHOW items on: one that no
        -- container takes would leave a hole. (The packs worn on the back go
        -- in: a carried container refuses them except in a catalogue's
        -- squares, Inventory::add -- they were missing until 2026-10-29.)
        for i = r * COLS + 1, #list do
            if #now >= SHOW then
                break
            end
            local id = list[i]
            if core.container_add(player, Y, BOX, id, core.item_stack(id), "source") == 0 then
                table.insert(now, id)
            end
        end
        held[player] = now
        core.container_search(player, Y, BOX, query[player] or "")
        core.container_tabs(player, Y, BOX, labels, tab[player] or 1)
        core.container_scroll(player, Y, BOX, if #list > 0 then r * COLS / #list else 0,
                              if #list > SHOW then SHOW / #list else 0)
    end

    open_for = function(player: number)
        -- The server's to say: a survival world shuts it to everybody (its
        -- "creative" is "nobody" until /perm says otherwise).
        if not core.has_perm(player, "creative") then
            core.notice(player, "Il catalogo non e' aperto a te in questo mondo.")
            return
        end
        -- Emptied first: a carried container is saved with the world, and what
        -- a catalogue held before a restart is not in `held` to be taken out.
        core.container_clear(player, Y, BOX)
        held[player] = {}
        core.container_show(player, Y, BOX, SHOW + 1, player)
        fill(player)
    end

    -- After the mods have loaded, because the item form of a block is minted then:
    -- a list built at load time is a list of the engine's own blocks and nothing
    -- else. core:world_ready is the event that says "everybody has registered".
    core.event.on("core:world_ready", function()
        items = {}
        kind_of = {}
        local has: { [string]: boolean } = {}
        for id = 1, core.item_count() - 1 do
            if core.item_name(id) ~= "" then
                table.insert(items, id)
                kind_of[id] = core.item_kind(id)
                has[kind_of[id]] = true
            end
        end
        kinds = { "" }
        labels = "All"
        for _, s in SORTS do
            if has[s.kind] then
                kinds[#kinds + 1] = s.kind
                labels ..= "|" .. s.label
            end
        end

        -- The box is the sandbox's set piece: the Inferno loads this mod for
        -- the catalogue (C), and mods/guard's square is what makes a world the sandbox.
        if core.node_id("guard:cloud") ~= 0 and core.plaza() ~= nil then
            core.set_block(BX, BY, BZ, BOX)
        end
        core.log(`creative: {#items} item(s), box at {BX} {BY} {BZ}`)
    end)

    core.event.on("core:used", function(ev)
        if ev.id ~= BOX then
            return
        end

        -- Claimed, like the chest and the table: a right click is a use before it
        -- is a placement, and without this the same click would open the catalogue
        -- and build whatever is in hand on top of the box.
        ev.cancel = true
        open_for(ev.player :: number)
    end)

    -- The box beside the grid, narrowed on every key, and the tabs under it.
    core.event.on("core:ui_click", function(ev)
        if ev.panel ~= "core:chest" or held[ev.player] == nil then
            return
        end
        if ev.id == "search" then
            query[ev.player] = string.sub(ev.text, 1, 64)
        elseif ev.id == "tab" then
            local t = tonumber(ev.text) or 1
            tab[ev.player] = if kinds[t] ~= nil then t else 1
        else
            return
        end
        row[ev.player] = 0
        fill(ev.player)
    end)

    -- Creative mode, /creative on|off: flying without the pack, no blows taken,
    -- digging as fast as the engine lets a body dig. "admin" on a server; in a
    -- world of the title screen its one player is the owner, so it is theirs.
    -- Kept by name, so it comes back with them after a restart.
    local mode: { [number]: boolean } = {}   -- who has it applied, now

    local function fly(player: number, on: boolean)
        -- mods/jetpack owns flight where it is loaded; elsewhere the world's
        -- own flying speed (0 in a puzzle world) is what player_fly gives back.
        if not pcall(core.event.emit, "jetpack:free", { player = player, on = on }) and on then
            core.player_fly(player, true)
        end
    end

    local function apply(player: number, on: boolean)
        mode[player] = on
        if on then
            core.player_factors(player, 1, 10, 0, 1, "creative")
        else
            core.player_factors(player, 1, 1, 1, 1, "creative")
        end
        fly(player, on)
    end

    local function kept(player: number): boolean
        return core.storage_get("on:" .. core.player_name(player)) == "1"
    end

    core.event.on("core:tick", function()
        local here: { [number]: boolean } = {}
        for _, p in core.players() do
            here[p] = true
            if mode[p] == nil then
                if kept(p) then apply(p, true) else mode[p] = false end
            end
        end
        for p in mode do
            if not here[p] then mode[p] = nil end
        end
    end)

    core.command("creative", "[on|off|text] -- creative mode, or the catalogue narrowed to the text")

    core.event.on("core:command", function(ev)
        if ev.name ~= "creative" then
            return
        end
        local arg = string.lower(string.match(ev.args, "^%s*(.-)%s*$") or "")
        if arg == "on" or arg == "off" then
            if not core.has_perm(ev.player, "admin") then
                core.chat(ev.player, "Creative mode is for admins on this server.")
                return
            end
            apply(ev.player, arg == "on")
            core.storage_set("on:" .. core.player_name(ev.player), if arg == "on" then "1" else "")
            core.chat(ev.player, if arg == "on" then "Creative mode on: {key:f} flies, {key:c} opens the catalogue."
                                                else "Creative mode off.")
            return
        end
        query[ev.player] = string.sub(ev.args, 1, 64)
        row[ev.player] = 0
        open_for(ev.player :: number)
    end)

    -- /kill: your own body for anybody stuck, somebody else's for a moderator.
    -- Hit until it falls, a body's worth each time, so armour wears a little
    -- and not to nothing; a creative body is made hurtable for the moment.
    core.command("kill", "[name] -- die and go back to your bed or the spawn")
    core.event.on("core:command", function(ev)
        if ev.name ~= "kill" then
            return
        end
        local name = string.match(ev.args, "^%s*(%S*)") or ""
        local who = ev.player
        if name ~= "" and name ~= core.player_name(ev.player) then
            if not core.has_perm(ev.player, "moderator") then
                core.chat(ev.player, "Only a moderator may /kill somebody else.")
                return
            end
            who = 0
            for _, p in core.players() do
                if core.player_name(p) == name then who = p end
            end
            if who == 0 then
                core.chat(ev.player, `Nobody called {name} is here.`)
                return
            end
        end
        if mode[who] then core.player_factors(who, 1, 10, 1, 1, "creative") end
        for _ = 1, 100 do
            local hp = core.health(who)
            if hp <= 0 or core.damage(who, hp) == 0 then break end
        end
        if mode[who] then core.player_factors(who, 1, 10, 0, 1, "creative") end
        if who ~= ev.player then core.chat(ev.player, `{name} killed.`) end
    end)

    turn = function(player: number, by: number)
        if held[player] == nil then
            return   -- never opened: nothing to turn
        end
        row[player] = (row[player] or 0) + by
        fill(player)
    end

    core.event.on("core:net_message", function(ev)
        if ev.text == "open" then
            open_for(ev.player :: number)
        elseif ev.text == "up" or ev.text == "down" then
            turn(ev.player :: number, if ev.text == "up" then -1 else 1)
        end
    end)
end

if side ~= "server" then
    core.event.on("core:input", function(ev)
        local say = if ev.action == "key_c" then "open"
            elseif ev.action == "wheel_up" then "up"
            elseif ev.action == "wheel_down" then "down"
            else nil
        if say == nil then
            return
        end
        if not serving then
            core.net.send(0, say)
        elseif say == "open" then
            open_for(ev.player :: number)
        else
            turn(ev.player :: number, if say == "up" then -1 else 1)
        end
    end)
end
