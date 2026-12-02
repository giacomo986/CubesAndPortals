--!strict
-- film: a world to shoot video in (tools/film.sh), in every room.
--
--   - the clock stands still (day_cycle off), no weather of its own, no
--     hunger, the bag kept on a death: a take is not spoilt by dusk, rain or a
--     grave. /time noon|dusk|night still sets the light by hand;
--   - /mark NAME    keeps where you stand and look, with the room;
--   - /shot         lists the marks; /shot NAME goes there, from any room;
--     /shot next    the mark after the last one gone to, in the order made;
--   - /unmark NAME  forgets one.
--
-- The marks are in shared storage, so every room reads the same list. A mark
-- in another room is reached by core.room_send to its spawn and then, once
-- the body is there, core.player_place onto the mark.
if core.side() == "client" then
    return
end

core.set_rule("day_cycle", "off")
core.set_rule("weather_cycle", "off")
core.set_rule("hunger", "off")
core.set_rule("keep_bag", "on")

type Mark = { name: string, room: string, x: number, y: number, z: number, lx: number, ly: number, lz: number }

local function read_marks(): { Mark }
    local out: { Mark } = {}
    for _, line in string.split(core.shared_storage_get("marks"), "\n") do
        local f = string.split(line, " ")
        if #f == 8 then
            table.insert(out, {
                name = f[1], room = f[2],
                x = tonumber(f[3]) or 0, y = tonumber(f[4]) or 0, z = tonumber(f[5]) or 0,
                lx = tonumber(f[6]) or 0, ly = tonumber(f[7]) or 0, lz = tonumber(f[8]) or 1,
            })
        end
    end
    return out
end

local function write_marks(marks: { Mark })
    local lines = {}
    for _, m in marks do
        table.insert(lines, string.format("%s %s %.2f %.2f %.2f %.3f %.3f %.3f",
            m.name, m.room, m.x, m.y, m.z, m.lx, m.ly, m.lz))
    end
    core.shared_storage_set("marks", table.concat(lines, "\n"))
end

local function place(p: number, m: Mark)
    core.player_place(p, m.x, m.y, m.z, m.lx, m.ly, m.lz)
end

-- To a mark: here at once, elsewhere by way of that room's spawn.
local function go(p: number, m: Mark)
    local who = core.player_name(p)
    core.shared_storage_set("last:" .. who, m.name)
    if m.room == core.room() then
        place(p, m)
        core.chat(p, `Shot {m.name}.`)
        return
    end
    core.shared_storage_set("go:" .. who, m.name)
    if not core.room_send(p, m.room) then
        core.shared_storage_set("go:" .. who, "")
        core.chat(p, `No room {m.room} on this server.`)
    end
end

local function find(marks: { Mark }, name: string): (Mark?, number)
    for i, m in marks do
        if m.name == name then
            return m, i
        end
    end
    return nil, 0
end

-- Turns a player where they stand: a camera aimed exactly, which a mouse is not.
local function face(p: number, lx: number, ly: number, lz: number): boolean
    local x, y, z = core.player_pos(p)
    local n = math.sqrt(lx * lx + ly * ly + lz * lz)
    if x == nil or n < 1e-6 then
        return false
    end
    core.player_place(p, x, y, z, lx / n, ly / n, lz / n)
    return true
end

core.command("look", "DEGREES [PITCH] -- face that way: 0 north (-Z), 90 east (+X); pitch up from level", "admin")
core.command("lookat", "X Y Z -- face that point", "admin")
core.command("mark", "NAME -- keep where you stand and look as a shot (/shot NAME)", "admin")
core.command("unmark", "NAME -- forget a shot", "admin")
core.command("shot", "[NAME|next] -- the shots kept, or go to one from any room", "admin")
core.event.on("core:command", function(ev)
    local p = ev.player
    local word = string.match(ev.args, "^%s*(%S*)") or ""
    if ev.name == "look" then
        local yaw, pitch = string.match(ev.args, "^%s*(%-?[%d%.]+)%s*(%-?[%d%.]*)")
        local a, b = math.rad(tonumber(yaw) or 0), math.rad(tonumber(pitch) or 0)
        if yaw == nil or not face(p, math.sin(a) * math.cos(b), math.sin(b), -math.cos(a) * math.cos(b)) then
            core.chat(p, "Usage: /look DEGREES [PITCH] (0 north, 90 east)")
        end
    elseif ev.name == "lookat" then
        local tx, ty, tz = string.match(ev.args, "^%s*(%-?[%d%.]+)%s+(%-?[%d%.]+)%s+(%-?[%d%.]+)")
        local x, y, z = core.player_pos(p)
        if tx == nil or x == nil
            or not face(p, (tonumber(tx) or 0) - x, (tonumber(ty) or 0) - (y + 1.62), (tonumber(tz) or 0) - z) then
            core.chat(p, "Usage: /lookat X Y Z")
        end
    elseif ev.name == "mark" then
        local x, y, z = core.player_pos(p)
        local lx, ly, lz = core.player_look(p)
        if word == "" or not string.match(word, "^[%w_%-]+$") then
            core.chat(p, "Usage: /mark NAME (letters, digits, - and _)")
        elseif x == nil or lx == nil then
            core.chat(p, "Move a step first: the server has no place for you yet.")
        else
            local marks = read_marks()
            local m: Mark = { name = word, room = core.room(), x = x, y = y, z = z, lx = lx, ly = ly, lz = lz }
            local old, i = find(marks, word)
            if old then marks[i] = m else table.insert(marks, m) end
            write_marks(marks)
            core.chat(p, string.format("Shot %s kept: %s %.1f %.1f %.1f.", word, m.room, x, y, z))
        end
    elseif ev.name == "unmark" then
        local marks = read_marks()
        local old, i = find(marks, word)
        if old then
            table.remove(marks, i)
            write_marks(marks)
            core.chat(p, `Shot {word} forgotten.`)
        else
            core.chat(p, `No shot {word}.`)
        end
    elseif ev.name == "shot" then
        local marks = read_marks()
        if #marks == 0 then
            core.chat(p, "No shots yet: /mark NAME where the camera should stand.")
        elseif word == "" then
            for i, m in marks do
                core.chat(p, string.format("%d. %s -- %s %.0f %.0f %.0f", i, m.name, m.room, m.x, m.y, m.z))
            end
        elseif word == "next" then
            local _, i = find(marks, core.shared_storage_get("last:" .. core.player_name(p)))
            go(p, marks[i % #marks + 1])
        else
            local m = find(marks, word) or marks[tonumber(word) or 0]
            if m then go(p, m) else core.chat(p, `No shot {word}: /shot lists them.`) end
        end
    end
end)

-- Rooms without mods/rules stop their clock here; with it, it does the same
-- from the rule. Then, a few times a second, whoever was sent here for a mark
-- is put on it once their body has arrived.
local started = false
local ticks = 0
core.event.on("core:tick", function()
    if not started then
        started = true
        core.set_day_cycle(false)
    end
    ticks += 1
    if ticks % 5 ~= 0 then
        return
    end
    for _, p in core.players() do
        local who = core.player_name(p)
        local want = core.shared_storage_get("go:" .. who)
        if want ~= "" and core.player_pos(p) ~= nil then
            local m = find(read_marks(), want)
            if m and m.room == core.room() then
                core.shared_storage_set("go:" .. who, "")
                place(p, m)
                core.chat(p, `Shot {m.name}.`)
            end
        end
    end
end)
