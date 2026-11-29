--!strict
-- passport: the friend servers a player has come from, and post between them.
--
-- Every time a portal brings a player in from a friend server (--federation,
-- /friend; core:arrived) their passport takes that server's stamp, kept by
-- their identity on this server. /passport shows it: each server and how many
-- times.
--
-- A LETTERBOX sends to a player on a friend server: right click it, then
-- either a parcel -- what is in the hand, up to a stack -- or a letter, to
-- "name@server". It goes by core.fed_send to this mod there, which keeps it
-- and gives it to them the next time they are in (a parcel into the bag, a
-- letter in the chat). A friend that is not a friend sends the parcel back
-- into the hand at once. The line between servers is not kept, so post waits
-- in an OUTBOX, numbered, until the other side says it has it ("ack"): sent
-- again every RETRY seconds while this server runs, for TRIES times (three
-- days of it), and then a parcel comes back to its sender. The other side
-- keeps the last numbers it took from each server, so post sent twice is
-- given once.

local LETTERBOX = core.register_node("passport:letterbox", 190, 40, 40, true, 0, "upright", 0, 2.0, "wood")
core.node_box(LETTERBOX, 0.15, 0.0, 0.15, 0.85, 0.95, 0.85)
core.register_item("passport:passport", 1)
core.register_model("passport:passport_held", "passport_held.gltf")   -- tools/make_held_models.py
core.recipe_shaped("passport:passport", 1, "cane:paper animals:leather cane:paper")
core.recipe_shaped("passport:letterbox", 1,
    "furnace:iron_ingot furnace:iron_ingot furnace:iron_ingot",
    "furnace:iron_ingot timber:planks      furnace:iron_ingot",
    "-                  timber:planks      -")

-- A player's own key into the mod's storage: their identity, or their name.
local function who(p: number): string
    local k = core.player_key(p)
    return string.sub(if k ~= "" then k else "name:" .. string.lower(core.player_name(p)), 1, 48)
end

-- Stamps: "server=count" by ";".
local function stamps_of(p: number): { [string]: number }
    local out = {}
    for name, n in string.gmatch(core.storage_get("stamps:" .. who(p)), "([^=;]+)=(%d+)") do
        out[name] = tonumber(n) or 0
    end
    return out
end

local function save_stamps(p: number, s: { [string]: number })
    local parts = {}
    for name, n in s do
        table.insert(parts, `{name}={n}`)
    end
    table.sort(parts)
    core.storage_set("stamps:" .. who(p), table.concat(parts, ";"))
end

core.event.on("core:arrived", function(ev)
    local s = stamps_of(ev.player)
    local first = s[ev.from] == nil
    s[ev.from] = (s[ev.from] or 0) + 1
    save_stamps(ev.player, s)
    core.notice(ev.player, if first then `A new stamp in your passport: {ev.from}` else `Passport stamped: {ev.from}`)
end)

local function show_passport(p: number)
    local s = stamps_of(p)
    local names = {}
    for name in s do
        table.insert(names, name)
    end
    table.sort(names)
    local page = { "# Passport", `> {core.player_name(p)}`, "" }
    if #names == 0 then
        table.insert(page, "No stamps yet: a portal to a friend server brings the first.")
    else
        for _, name in names do
            table.insert(page, `- **{name}**, {s[name]} time{if s[name] == 1 then "" else "s"}`)
        end
        table.insert(page, "")
        table.insert(page, `{#names} server{if #names == 1 then "" else "s"} visited.`)
    end
    core.page_show(p, "passport", table.concat(page, "\n"))
end

core.page_register("passport", "Passport")
core.command("passport", "-- the friend servers your passport is stamped by")
core.event.on("core:command", function(ev)
    if ev.name == "passport" then
        show_passport(ev.player)
    end
end)

-- ------------------------------------------------------------------ the post

-- The outbox: one line a piece of post, "n\tserver\ttries\ttext".
local RETRY, TRIES = 60, 4320
local function outbox(): { string }
    local kept = core.storage_get("out")
    return if kept == "" then {} else string.split(kept, "\n")
end
local function save_out(lines: { string })
    core.storage_set("out", table.concat(lines, "\n"))
end

-- Sends post and keeps it until answered: false when the outbox is full or
-- the server is no friend that takes post.
local function post(server: string, text: string): boolean
    local lines = outbox()
    local n = (tonumber(core.storage_get("out_n")) or 0) + 1
    local line = `{n}\t{server}\t0\t{text}`
    if #core.storage_get("out") + #line + 1 > 16000 or not core.fed_send(server, `#{n}\t{text}`) then
        return false
    end
    core.storage_set("out_n", tostring(n))
    table.insert(lines, line)
    save_out(lines)
    return true
end

local function drop_out(server: string, n: string)
    local lines = outbox()
    for i, line in lines do
        if string.match(line, "^(%d+)\t") == n and string.match(line, "^%d+\t([^\t]+)\t") == server then
            table.remove(lines, i)
            save_out(lines)
            return
        end
    end
end

local function said(item: string): string
    return (string.gsub(string.match(item, ":(.+)$") or item, "_", " "))
end

local at_box: { [number]: { number } } = {}

local function show_box(p: number, told: string?)
    local held = core.held_item(p)
    local page = { "# Letterbox", "> To a player on a friend server: name@server", "" }
    if held ~= "" then
        local n = math.min(core.bag_count(p, held), core.item_stack(core.item_id(held)))
        table.insert(page, `?[parcel of {n} {said(held)} to name@server](act:parcel {"{text}"})`)
    else
        table.insert(page, "Hold something to send it as a parcel.")
    end
    table.insert(page, `?[letter: name@server and what it says](act:letter {"{text}"})`)
    if told then
        table.insert(page, "")
        table.insert(page, `> {told}`)
    end
    core.page_show(p, "letterbox", table.concat(page, "\n"))
end

core.page_register("letterbox", "Letterbox")
core.event.on("core:used", function(ev)
    if ev.id == LETTERBOX then
        at_box[ev.player] = { ev.x, ev.y, ev.z }
        show_box(ev.player)
        ev.cancel = true
    end
end)

local function near_box(p: number): boolean
    local b = at_box[p]
    local px, py, pz = core.player_pos(p)
    return b ~= nil and px ~= nil and core.get_block(b[1], b[2], b[3]) == LETTERBOX
        and (px - b[1]) ^ 2 + (py - b[2]) ^ 2 + (pz - b[3]) ^ 2 < 8 * 8
end

core.event.on("core:page_action", function(ev)
    if ev.page ~= "letterbox" then
        return
    end
    local p = ev.player
    if not near_box(p) then
        show_box(p, "Too far from the letterbox.")
        return
    end
    if core.is_muted(p) then   -- /mute holds the post as it holds /msg
        show_box(p, "You are muted: nothing can be sent.")
        return
    end
    local kind, rest = string.match(ev.id, "^(%a+) (.*)$")
    local to, server, words = string.match(rest or "", "^%s*([^@%s]+)@(%S+)%s*(.*)$")
    if kind == nil or to == nil or server == nil then
        show_box(p, "Write it as name@server.")
        return
    end
    local from = core.player_name(p)
    if kind == "parcel" then
        local held = core.held_item(p)
        if held == "" then
            show_box(p, "Nothing in the hand.")
            return
        end
        local n = core.take_item(p, held, math.min(core.bag_count(p, held), core.item_stack(core.item_id(held))))
        if n <= 0 then
            return
        end
        if post(server, `parcel\t{to}\t{from}\t{held}\t{n}`) then
            show_box(p, `Sent {n} {said(held)} to {to} on {server}.`)
        else
            core.give_item(p, held, n)
            show_box(p, `No friend server called {server} takes post from here, or the outbox is full.`)
        end
    elseif kind == "letter" then
        if words == "" then
            show_box(p, "A letter needs something in it: name@server and then the words.")
        elseif post(server, `letter\t{to}\t{from}\t{string.sub(words :: string, 1, 600)}`) then
            show_box(p, `Your letter to {to} on {server} is on its way.`)
        else
            show_box(p, `No friend server called {server} takes post from here, or the outbox is full.`)
        end
    end
end)

-- Post that came for somebody here: kept by their name until they are in.
local function keep_for(to: string, line: string): boolean
    local key = "post:" .. string.sub(string.lower(to), 1, 40)
    local kept = core.storage_get(key)
    if #kept + #line + 1 > 4000 then
        return false
    end
    core.storage_set(key, if kept == "" then line else kept .. "\n" .. line)
    return true
end

core.event.on("core:fed_message", function(ev)
    local text = ev.text :: string
    local acked = string.match(text, "^ack\t(%d+)$")
    if acked then
        drop_out(ev.server, acked)
        return
    end
    -- "#n\t" before the post: numbered, to be answered. Post without it is
    -- from a server that does not keep an outbox, taken as it is.
    local n, body = string.match(text, "^#(%d+)\t(.*)$")
    if n then
        text = body :: string
    end
    local kind, to = string.match(text, "^(%a+)\t([^\t]+)\t")
    if kind ~= "parcel" and kind ~= "letter" or to == nil then
        return
    end
    if n then
        local seen_key = "seen:" .. string.sub(ev.server, 1, 60)
        local seen = core.storage_get(seen_key)
        if string.find("," .. seen .. ",", "," .. n .. ",", 1, true) == nil then
            if not keep_for(to, `{ev.server}\t{text}`) then
                return   -- no room: not answered, so it comes again later
            end
            local ids = string.split(seen, ",")
            if seen == "" then ids = {} end
            table.insert(ids, n)
            while #ids > 50 do table.remove(ids, 1) end
            core.storage_set(seen_key, table.concat(ids, ","))
        end
        core.fed_send(ev.server, `ack\t{n}`)
    else
        keep_for(to, `{ev.server}\t{text}`)
    end
end)

-- Post not answered yet goes again; post never answered is given up, and a
-- parcel goes back to whoever sent it.
local function step_outbox()
    local lines, kept, changed = outbox(), {}, false
    for _, line in lines do
        local n, server, tries, text = string.match(line, "^(%d+)\t([^\t]+)\t(%d+)\t(.*)$")
        if n == nil then
            changed = true
            continue
        end
        local t = (tonumber(tries) :: number) + 1
        if t > TRIES then
            local kind, to, from, item, count = string.match(text :: string, "^(%a+)\t([^\t]+)\t([^\t]+)\t([^\t]+)\t(%d+)$")
            if kind == "parcel" then
                keep_for(from :: string, `{server}\tback\t{from}\t{to}\t{item}\t{count}`)
            end
            changed = true
            continue
        end
        core.fed_send(server :: string, `#{n}\t{text}`)
        table.insert(kept, `{n}\t{server}\t{t}\t{text}`)
        changed = true
    end
    if changed then save_out(kept) end
end

local since, since_out = 0.0, 0.0
core.event.on("core:tick", function(ev)
    since += ev.dt
    since_out += ev.dt
    if since_out >= RETRY then
        since_out = 0
        step_outbox()
    end
    if since < 2 then
        return
    end
    since = 0
    for _, p in core.players() do
        local key = "post:" .. string.sub(string.lower(core.player_name(p)), 1, 40)
        local kept = core.storage_get(key)
        if kept ~= "" then
            core.storage_set(key, "")
            for line in string.gmatch(kept, "[^\n]+") do
                local server, kind, _, from, a, b = string.match(line, "^([^\t]+)\t(%a+)\t([^\t]+)\t([^\t]+)\t([^\t]+)\t?(.*)$")
                if kind == "parcel" and a then
                    local n = tonumber(b) or 0
                    if core.item_id(a) == 0 then
                        core.chat(p, `A parcel from {from} on {server}: {n} {said(a)}, which this world does not know.`)
                    else
                        local left = n - core.give_item(p, a, n)
                        if left > 0 then
                            local px, py, pz = core.player_pos(p)
                            if px then
                                core.drop_item(math.floor(px), math.floor(py), math.floor(pz), core.item_id(a), left)
                            end
                        end
                        core.chat(p, `A parcel from {from} on {server}: {n} {said(a)}.`)
                    end
                elseif kind == "back" and a then
                    -- Ours, never taken: from is who it was for, a the item, b how many.
                    local n = tonumber(b) or 0
                    local left = n - core.give_item(p, a, n)
                    if left > 0 then
                        local px, py, pz = core.player_pos(p)
                        if px then
                            core.drop_item(math.floor(px), math.floor(py), math.floor(pz), core.item_id(a), left)
                        end
                    end
                    core.chat(p, `Your parcel to {from} on {server} never got there: {n} {said(a)} back.`)
                elseif kind == "letter" and a then
                    local words = if b ~= "" then a .. "\t" .. (b :: string) else a
                    core.chat(p, `A letter from {from} on {server}: "{words}"`)
                end
            end
        end
    end
end)
