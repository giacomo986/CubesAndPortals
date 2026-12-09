--!strict
-- french: a card table for the French deck, two cells by two, blue felt, and
-- the games played on it, one module each under games/: burraco, canasta,
-- machiavelli, Texas hold'em, blackjack, hearts, klondike and spider (two patiences).
--
-- The table is put down and sat at as mods/scala's: right click and you sit,
-- the body at the seat holding its cards up, the camera its eye with the
-- cursor free, V the view from above; right click again for the menu (which
-- game, how many, the rules of each, get up). A seat nobody sits in is
-- played by the table. A card of your hand is picked with a click and dragged
-- to move it; what a click on the felt or a button under the table does is
-- the game's.
--
-- This file is the table: the seats, the menu, the store, the line each
-- player is told, the camera, the hands, the cards flying where they go and
-- the buttons. A game (games/*.luau) returns a table:
--   id, title, choices = { { n, label, variant? } ... } (T.variant the one
--     chosen, "" none), rules = { lines }
--   server: start(T) a match for T.n; deal(T) the next hand; act(T, seat,
--     words) -> refusal?; due(T) -> the seats that must act now; bot(T, seat)
--     one move; auto(T) -> true when it moved on by itself (a trick taken, the
--     dealer's turn); view(T, seat) -> what that seat may know (a table).
--     T.phase is the game's: "play", or "hand" / "match" when one is over
--     (a click deals the next / starts again). T.g is the game's own state.
--   client: hand(v) -> this player's cards or nil; counts(v) -> how many
--     each seat holds (index seat + 1) or nil; draw(D, v) the felt;
--     click(D, v, what) -> words to send or nil; button(D, v, id) -> words;
--     hud(D, v) -> the line under the table and the hint, buttons put with
--     D.button; from_above = true to sit looking down on the table, above =
--     { distance, toward the viewer, pitch } for a nearer camera from above;
--     release(D, v, what) -> words, when the button comes up after a click on
--     the felt (D.held is true while it is down, D.cursor(a) where it points).
--     flat = true: no card under the cursor lifted to the eye;
-- The SERVER deals and decides everything and keeps every table across a
-- restart; a player's machine is told the table and its own cards only.

local side    = core.side()
local serving = side ~= "client"
local drawing = side ~= "server"

local L = require("@self/lib")

local GAMES: { any } = {
    require("@self/games/burraco"),
    require("@self/games/canasta"),
    require("@self/games/machiavelli"),
    require("@self/games/holdem"),
    require("@self/games/blackjack"),
    require("@self/games/hearts"),
    require("@self/games/klondike"),
    require("@self/games/spider"),
}
local BY_ID: { [string]: any } = {}
for _, g in GAMES do
    BY_ID[g.id] = g
end

local TOP = 0.775
local CW, CH = 0.1, 0.16
local SEAT_R = 1.35
local GRIP_FWD, GRIP_UP = 0.35, 1.07
local GRIP_EYE = { 0.0, -0.22, -0.36 }
local EYE_H = 1.5

-- Each player's own ways at the table (menu > Options), kept by the server
-- under their name and told to their machine as "opt" and one digit each, the
-- value's place from 1. The first value is the default.
-- (lang: the labels and values are drawn as "{}: {}", each in it.txt/pt.txt)
local OPTS: { { any } } = {
    { "hand", "Card under the cursor rises, in the hand", { "on", "off" } },
    { "rise", "How much it rises in the hand", { "a little", "a lot" } },
    { "felt", "Card under the cursor rises, on the table", { "on", "off" } },
    { "name", "Name of the card under the cursor", { "on", "off" } },
    { "fly", "Cards flying", { "normal", "fast", "slow", "off" } },
    { "drag", "Drag cards in the hand", { "on", "off" } },
}

local function key_of(x: number, y: number, z: number): string
    return `{x},{y},{z}`
end

local function cell_of(key: string): (number, number, number)
    local w = string.split(key, ",")
    return tonumber(w[1]) or 0, tonumber(w[2]) or 0, tonumber(w[3]) or 0
end

-- The way behind a cell turned `facing`, and its right (as mods/scala's table).
local BACK = { [0] = { 0, -1 }, [1] = { -1, 0 }, [2] = { 0, 1 }, [3] = { 1, 0 } }

local function cells_of(x: number, z: number, facing: number): { { number } }
    local b, r = BACK[facing], BACK[(facing + 3) % 4]
    return { { x, z }, { x + b[1], z + b[2] }, { x + r[1], z + r[2] }, { x + b[1] + r[1], z + b[2] + r[2] } }
end

local function middle_of(x: number, z: number, facing: number): (number, number)
    local b, r = BACK[facing], BACK[(facing + 3) % 4]
    return x + 0.5 + (b[1] + r[1]) / 2, z + 0.5 + (b[2] + r[2]) / 2
end

local function seat_yaw(facing: number, n: number, q: number): number
    return facing * math.pi / 2 + q * 2 * math.pi / math.max(n, 1)
end

local heard: (string) -> () = function(_) end
local from_client: (number, string) -> () = function(_, _) end

-- ==================================================================== server

if serving then
    core.net.open()

    local function node(name: string, model: string): number
        local id = core.register_node(name, 30, 90, 50, true, 0, "upright", 0, 1.0, "wood")
        core.node_model(id, core.register_model(name, model))
        core.node_box(id, 0, 0, 0, 1, TOP, 1)
        return id
    end
    local TABLE = node("french:table", "table.gltf")
    core.register_model("french:table_held", "table_held.gltf")   -- the table, small (tools/make_held_models.py)
    local PART = node("french:table_part", "part.gltf")
    core.node_drop(PART, TABLE)
    core.recipe_shaped("french:table", 1,
        "timber:planks timber:planks timber:planks",
        "timber:planks timber:stick  timber:planks",
        "timber:stick  -             timber:stick")

    local BOT_WAIT = 0.9

    local tables: { [string]: any } = {}
    local menu_of: { [number]: string } = {}

    local function fresh(facing: number): any
        return { facing = facing, n = 4, humans = {}, game = "", phase = "idle", g = {}, timer = 0, variant = "" }
    end

    local function seat_of(T: any, p: number): number
        for s, q in T.humans do
            if q == p then
                return s
            end
        end
        return -1
    end

    local function seat_spot(key: string, T: any, n: number, q: number): (number, number, number, number)
        local x, y, z = cell_of(key)
        local mx, mz = middle_of(x, z, T.facing)
        local a = seat_yaw(T.facing, n, q)
        return mx + SEAT_R * math.sin(a), y, mz + SEAT_R * math.cos(a), a
    end

    local function seat_free(key: string, T: any, n: number, q: number): boolean
        local bx, y, bz = seat_spot(key, T, n, q)
        local cx, cz = math.floor(bx), math.floor(bz)
        return core.get_block(cx, y, cz) == 0 and core.get_block(cx, y + 1, cz) == 0
    end

    local function seat_body(p: number, text: string)
        local w = string.split(text, " ")
        local T = if w[1] == "sit" then tables[w[2]] else nil
        local q = tonumber(w[3] or "") or -1
        if T and q >= 0 then
            if seat_free(w[2], T, T.n, q) then
                local bx, y, bz, a = seat_spot(w[2], T, T.n, q)
                core.player_place(p, bx, y, bz, -math.sin(a), 0, -math.cos(a))
            end
            core.player_clip(p, "cards")
        elseif w[1] == "sit" or w[1] == "out" then
            core.player_clip(p, "")
        end
    end

    local function tell(player: number, text: string)
        seat_body(player, text)
        if drawing then
            heard(text)
        else
            L.send(player, text)
        end
    end

    -- ------------------------------------------------------------ keeping

    local function keep_one(key: string, T: any)
        local saved = {}
        for k, v in T do
            if k ~= "humans" and k ~= "timer" then
                saved[k] = v
            end
        end
        core.storage_set("t" .. key, L.enc(saved))
    end

    local function keep_list()
        local keys = {}
        for key in tables do
            table.insert(keys, key)
        end
        core.storage_set("tables", table.concat(keys, ";"))
    end

    core.event.on("core:world_ready", function()
        for _, key in string.split(core.storage_get("tables") or "", ";") do
            local saved = core.storage_get("t" .. key)
            if key ~= "" and saved and saved ~= "" then
                local ok, v = pcall(L.dec, saved)
                if ok and type(v) == "table" and (v.game == "" or BY_ID[v.game]) then
                    local T = fresh(0)
                    for k, x in v do
                        T[k] = x
                    end
                    T.humans, T.timer = {}, BOT_WAIT
                    tables[key] = T
                end
            end
        end
    end)

    -- ------------------------------------------------------------ telling

    local function line_for(key: string, T: any, p: number): string
        local me = seat_of(T, p)
        local names = {}
        for s = 0, T.n - 1 do
            local h = T.humans[s]
            table.insert(names, if h then L.word(core.player_name(h)) else "-")
        end
        local G = BY_ID[T.game]
        local v = if G and T.phase ~= "idle" then G.server.view(T, me) else {}
        return `s {key} {T.facing} {T.n} {if T.game == "" then "-" else T.game} {T.phase} {me} `
            .. `{table.concat(names, "|")} {L.enc(v)}`
    end

    local function everybody(key: string, T: any)
        keep_one(key, T)
        if drawing then
            local me = core.players()[1]
            if me then
                heard(line_for(key, T, me))
            end
        else
            for _, p in core.players() do
                L.send(p, line_for(key, T, p))
            end
        end
    end

    -- ------------------------------------------------------------ the table, in the world

    local function main_of(x: number, y: number, z: number): (number?, number?, number?)
        local id = core.get_block(x, y, z)
        if id == TABLE then
            return x, y, z
        elseif id ~= PART then
            return nil, nil, nil
        end
        for dx = -1, 1 do
            for dz = -1, 1 do
                local mx, mz = x + dx, z + dz
                if core.get_block(mx, y, mz) == TABLE then
                    for _, c in cells_of(mx, mz, core.get_facing(mx, y, mz)) do
                        if c[1] == x and c[2] == z then
                            return mx, y, mz
                        end
                    end
                end
            end
        end
        return nil, nil, nil
    end

    local function room_for(x: number, y: number, z: number, facing: number, self: boolean): boolean
        for i, c in cells_of(x, z, facing) do
            if not (self and i == 1) and core.get_block(c[1], y, c[2]) ~= 0 then
                return false
            end
        end
        return true
    end

    local function lay(x: number, y: number, z: number, facing: number)
        core.set_block(x, y, z, TABLE)
        core.set_facing(x, y, z, facing)
        for i, c in cells_of(x, z, facing) do
            if i > 1 then
                core.set_block(c[1], y, c[2], PART)
                core.set_facing(c[1], y, c[2], facing)
            end
        end
    end

    core.event.on("core:placed", function(ev)
        if ev.id ~= TABLE then
            return
        end
        local facing = core.get_facing(ev.x, ev.y, ev.z)
        if not room_for(ev.x, ev.y, ev.z, facing, true) then
            core.set_block(ev.x, ev.y, ev.z, 0)
            core.drop_item(ev.x, ev.y, ev.z, core.item_id("french:table"), 1)
            core.notice(ev.player, "No room for the table: it takes two cells by two")
            return
        end
        lay(ev.x, ev.y, ev.z, facing)
        tables[key_of(ev.x, ev.y, ev.z)] = nil
    end)

    local function gone(key: string)
        local T = tables[key]
        if T == nil then
            return
        end
        for _, p in T.humans do
            tell(p, "out")
        end
        tables[key] = nil
        keep_list()
        core.storage_set("t" .. key, "")
        if drawing then
            heard(`g {key}`)
        else
            for _, p in core.players() do
                L.send(p, `g {key}`)
            end
        end
    end

    core.event.on("core:pre_break", function(ev)
        local mx, my, mz = main_of(ev.x, ev.y, ev.z)
        if mx == nil or my == nil or mz == nil then
            return
        end
        for _, c in cells_of(mx, mz, core.get_facing(mx, my, mz)) do
            if not (c[1] == ev.x and c[2] == ev.z) then
                core.set_block(c[1], my, c[2], 0)
            end
        end
        gone(key_of(mx, my, mz))
    end)

    -- One on the spawn's square, once a world, where there is a square: south
    -- of the spawn, beside mods/scala's (mods/pipes' demo rebuilds x 65..,
    -- z 45..67 every start).
    local ready, laid = false, true
    core.event.on("core:world_ready", function()
        ready, laid = true, core.storage_get("plaza") == "1" or core.node_id("guard:cloud") == 0
            or core.plaza() == nil
    end)
    core.event.on("core:tick", function(_)
        local sx, sy, sz = core.world_spawn()
        if not ready or laid or sx == nil then
            return
        end
        local x0, y, z0 = math.floor(sx) + 9, math.floor(sy), math.floor(sz) + 8
        if not core.loaded(x0, y, z0) then
            return
        end
        laid = true
        core.storage_set("plaza", "1")
        for _, d in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 2, 0 }, { 0, 2 }, { 3, 0 } } do
            local x, z = x0 + d[1], z0 + d[2]
            local ok = room_for(x, y, z, 1, false)
            for _, c in cells_of(x, z, 1) do
                ok = ok and core.get_block(c[1], y + 1, c[2]) == 0 and core.get_block(c[1], y - 1, c[2]) ~= 0
            end
            if ok then
                lay(x, y, z, 1)
                core.log(`french: a table on the spawn's square at {x} {y} {z}`)
                return
            end
        end
        core.log("french: no room by the spawn for a table")
    end)

    local function table_at(x: number, y: number, z: number): (string, any)
        local key = key_of(x, y, z)
        local T = tables[key]
        if T == nil then
            T = fresh(core.get_facing(x, y, z))
            tables[key] = T
            keep_list()
        end
        return key, T
    end

    local function near(p: number, key: string, reach: number): boolean
        local x, y, z = cell_of(key)
        local T = tables[key]
        local mx, mz = middle_of(x, z, if T then T.facing else 0)
        local px, py, pz = core.player_pos(p)
        if px == nil then
            return false
        end
        return math.abs(px - mx) < reach and math.abs(py - y) < reach and math.abs(pz - mz) < reach
    end

    local function side_of(T: any, key: string, p: number): number
        local x, _, z = cell_of(key)
        local mx, mz = middle_of(x, z, T.facing)
        local px, _, pz = core.player_pos(p)
        local a = T.facing * math.pi / 2
        local wx, wz = (px or 0) - mx, (pz or 0) - mz
        local u = wx * math.cos(a) - wz * math.sin(a)
        local v = wx * math.sin(a) + wz * math.cos(a)
        return math.floor(math.atan2(u, v) / (2 * math.pi) * T.n + 0.5) % T.n
    end

    core.event.on("core:used", function(ev)
        if ev.id ~= TABLE and ev.id ~= PART then
            return
        end
        ev.cancel = true
        local mx, my, mz = main_of(ev.x, ev.y, ev.z)
        if mx == nil or my == nil or mz == nil then
            return
        end
        local key, T = table_at(mx, my, mz)
        local p = ev.player
        local s = seat_of(T, p)
        if s < 0 and core.is_muted(p) then
            core.notice(p, "You are muted: you cannot join a table")
            return
        end
        if s < 0 then
            local want = side_of(T, key, p)
            for k = 0, T.n - 1 do
                local q = (want + k) % T.n
                if T.humans[q] == nil and seat_free(key, T, T.n, q) then
                    s = q
                    break
                end
            end
            if s >= 0 then
                T.humans[s] = p
                T.timer = BOT_WAIT
            end
        end
        everybody(key, T)
        tell(p, `sit {key} {s}`)
    end)

    local function stand(T: any, p: number)
        local s = seat_of(T, p)
        if s >= 0 then
            T.humans[s] = nil
            T.timer = BOT_WAIT
        end
    end

    local function reseat(key: string, T: any, n: number)
        local people = {}
        for s, p in T.humans do
            table.insert(people, { s / T.n, p })
        end
        T.n, T.humans = n, {}
        for _, sp in people do
            local want = math.floor(sp[1] * n + 0.5) % n
            local put = -1
            for k = 0, n - 1 do
                local q = (want + k) % n
                if T.humans[q] == nil and seat_free(key, T, n, q) then
                    put = q
                    break
                end
            end
            if put >= 0 then
                T.humans[put] = sp[2]
            end
            tell(sp[2], `sit {key} {put}`)
        end
    end

    local function start(key: string, T: any, game: string, n: number)
        reseat(key, T, n)
        T.game, T.g, T.timer = game, {}, BOT_WAIT
        BY_ID[game].server.start(T)
    end

    -- ------------------------------------------------------------ the menu

    -- A panel of rows: { "label", text }, { id, text } a button across, or
    -- { { id, text }, { id, text } } two side by side.
    local function panel(name: string, rows: { any }, p: number)
        local h = 0.5
        for _, r in rows do
            h += if r[1] == "label" then 0.8 else 1.1
        end
        core.ui_define(name, 12, h + 0.2)
        local y = 0.4
        for _, r in rows do
            if r[1] == "label" then
                core.ui_label(name, 0.5, y, r[2])
                y += 0.8
            elseif type(r[1]) == "table" then
                for i, b in r do
                    core.ui_button(name, b[1], 0.5 + (i - 1) * 5.6, y, 5.4, 0.9, b[2])
                end
                y += 1.1
            else
                core.ui_button(name, r[1], 0.5, y, 11, 0.9, r[2])
                y += 1.1
            end
        end
        core.ui_show(name, true, p)
    end

    local function rules_panel(name: string, lines: { string }, p: number)
        core.ui_define(name, 20, 0.9 + #lines * 0.7 + 1.3)
        for i, l in lines do
            core.ui_label(name, 0.5, 0.4 + (i - 1) * 0.7, l)
        end
        local y = 0.6 + #lines * 0.7
        core.ui_button(name, "back", 0.5, y, 9.3, 0.9, "Back")
        core.ui_button(name, "close", 10.2, y, 9.3, 0.9, "Close")
        core.ui_show(name, true, p)
    end

    local function show_menu(p: number, key: string, T: any)
        menu_of[p] = key
        local name = `french:m{p}`
        local rows = {}
        local playing = T.game ~= "" and T.phase ~= "idle"
        if seat_of(T, p) < 0 then
            table.insert(rows, { "label", "Watching the game" })
        elseif playing then
            table.insert(rows, { "quit", `Quit the game ({BY_ID[T.game].title})` })
        end
        table.insert(rows, { "label", if seat_of(T, p) < 0 then "The games of this table:" else "What shall we play?" })
        for i = 1, #GAMES, 2 do
            local a, b = GAMES[i], GAMES[i + 1]
            if b then
                table.insert(rows, { { `game_{a.id}`, a.title }, { `game_{b.id}`, b.title } })
            else
                table.insert(rows, { `game_{a.id}`, a.title })
            end
        end
        table.insert(rows, { "opts", "Options" })
        table.insert(rows, { { "up", "Get up" }, { "close", "Close" } })
        panel(name, rows, p)
    end

    local function opt_code(p: number): string
        local code = core.storage_get("opt:" .. core.player_name(p))
        local out = ""
        for i, o in OPTS do
            local k = tonumber(string.sub(code, i, i)) or 1
            out ..= tostring(if k >= 1 and k <= #o[3] then k else 1)
        end
        return out
    end

    local function show_opts(p: number)
        local code = opt_code(p)
        local rows = { { "label", "Options (yours, at every table)" } }
        for i, o in OPTS do
            local k = tonumber(string.sub(code, i, i)) or 1
            table.insert(rows, { `o_{i}`, `{o[2]}: {o[3][k]}` })
        end
        table.insert(rows, { "back", "Back" })
        panel(`french:m{p}`, rows, p)
    end

    local function show_game(p: number, T: any, G: any)
        local rows = { { "label", G.title } }
        if seat_of(T, p) >= 0 then
            for i, c in G.choices do
                table.insert(rows, { `c_{G.id}_{i}`, c[2] })
            end
        end
        table.insert(rows, { `r_{G.id}`, "How to play" })
        table.insert(rows, { "back", "Back" })
        panel(`french:m{p}`, rows, p)
    end

    core.event.on("core:ui_click", function(ev)
        local p = ev.player
        if ev.panel ~= `french:m{p}` then
            return
        end
        core.ui_show(ev.panel, false, p)
        local key = menu_of[p] or ""
        local T = tables[key]
        if T == nil then
            return
        end
        local id = ev.id
        local seat = seat_of(T, p)
        local gid = string.match(id, "^game_(%a+)$")
        local rid = string.match(id, "^r_(%a+)$")
        local cid, ci = string.match(id, "^c_(%a+)_(%d+)$")
        if gid and BY_ID[gid] then
            show_game(p, T, BY_ID[gid])
            return
        elseif rid and BY_ID[rid] then
            rules_panel(ev.panel, BY_ID[rid].rules, p)
            return
        elseif id == "back" then
            show_menu(p, key, T)
            return
        elseif id == "opts" then
            show_opts(p)
            return
        elseif string.match(id, "^o_%d+$") then
            local i = tonumber(string.sub(id, 3)) or 0
            local o = OPTS[i]
            if o then
                local code = opt_code(p)
                local k = (tonumber(string.sub(code, i, i)) or 1) % #o[3] + 1
                code = string.sub(code, 1, i - 1) .. tostring(k) .. string.sub(code, i + 1)
                core.storage_set("opt:" .. core.player_name(p), code)
                tell(p, `opt {code}`)
            end
            show_opts(p)
            return
        elseif id == "up" then
            stand(T, p)
            tell(p, "out")
        elseif seat < 0 then
            return
        elseif id == "quit" then
            T.phase, T.game, T.g = "idle", "", {}
        elseif cid and BY_ID[cid] and BY_ID[cid].choices[tonumber(ci) or 0] then
            local ch = BY_ID[cid].choices[tonumber(ci) or 0]
            T.variant = ch[3] or ""
            start(key, T, cid, ch[1])
        else
            return
        end
        everybody(key, T)
    end)

    from_client = function(p: number, text: string)
        local w = string.split(text, " ")
        if w[1] == "hi" then
            tell(p, `opt {opt_code(p)}`)
            for key, T in tables do
                tell(p, line_for(key, T, p))
            end
            return
        end
        local key = w[2] or ""
        local T = tables[key]
        if T == nil then
            return
        end
        if w[1] == "menu" then
            show_menu(p, key, T)
            return
        end
        local s = seat_of(T, p)
        local G = BY_ID[T.game]
        if s < 0 or G == nil or not near(p, key, 8) then
            return
        end
        local why: string? = nil
        if w[1] == "new" then
            if T.phase == "hand" then
                G.server.deal(T)
            elseif T.phase == "match" then
                G.server.start(T)   -- (T.g as it was: a game may carry a count over)
            end
            T.timer = BOT_WAIT
        elseif w[1] == "act" and T.phase == "play" then
            why = G.server.act(T, s, { table.unpack(w, 3) })
            T.timer = math.max(T.timer, BOT_WAIT * 0.6)
        else
            return
        end
        if why then
            core.notice(p, why)
        end
        everybody(key, T)
    end

    if not drawing then
        core.event.on("core:net_message", function(ev)
            local text = L.joined(ev.player :: number, ev.text :: string)
            if text then
                from_client(ev.player :: number, text)
            end
        end)
    end

    local idle = 0.0
    core.event.on("core:tick", function(ev)
        for key, T in tables do
            local G = BY_ID[T.game]
            if next(T.humans) == nil or G == nil or T.phase ~= "play" then
                continue
            end
            T.timer -= ev.dt
            if T.timer > 0 then
                continue
            end
            local moved = false
            for _, s in G.server.due(T) do
                if T.humans[s] == nil then
                    G.server.bot(T, s)
                    moved = true
                    break
                end
            end
            local auto = G.server.auto
            local wait = BOT_WAIT
            if not moved and auto ~= nil then
                local r = (auto :: any)(T)
                if type(r) == "number" then   -- a move, and how soon the next
                    moved, wait = true, r
                else
                    moved = r == true
                end
            end
            if moved then
                T.timer = wait
                everybody(key, T)
            end
        end
        idle += ev.dt
        if idle < 1.0 then
            return
        end
        idle = 0.0
        local here = {}
        for _, p in core.players() do
            here[p] = true
        end
        for key, T in tables do
            for _, p in T.humans do
                if not (here[p] and near(p, key, 8)) then
                    stand(T, p)
                    if here[p] then
                        tell(p, "out")
                    end
                    everybody(key, T)
                end
            end
        end
    end)
end

-- ==================================================================== client

if drawing then
    type Seen = {
        key: string, x: number, y: number, z: number, mx: number, mz: number, facing: number,
        n: number, game: string, phase: string, me: number, names: { string }, v: any,
        hand: { number }, counts: { number },
        fly: { [number]: Flight }, rest: { [number]: { number } }, rest_t: { [number]: number }, loose: { [number]: boolean }, fresh: boolean, src: { number }?,
    }
    type Flight = { from: { number }, t0: number, flip: boolean }
    type Hit = { x: number, z: number, a: number, w: number, h: number, what: string }
    type Button = { id: string, label: string, x: number, y: number, w: number, h: number }

    local FLY_TIME = 0.35
    -- this player's options (OPTS), by id: the value's place from 1
    local opt: { [string]: number } = {}
    local function opt_on(id: string): boolean
        return (opt[id] or 1) == 1
    end
    -- how long a card flies: normal, fast, slow, or 0 (no flights)
    local function fly_time(): number
        return FLY_TIME * ({ 1, 0.5, 2, 0 })[opt.fly or 1]
    end
    -- what a card in the hand rises under the cursor
    local function hover_rise(): number
        return if not opt_on("hand") then 0 elseif opt_on("rise") then 0.02 else 0.05
    end
    local clock = 0
    local seen: { [string]: Seen } = {}
    local sitting: string? = nil
    local seat = -1
    local above = false
    local picked: { [number]: boolean } = {}
    local pressed: number? = nil
    local hits: { Hit } = {}
    local buttons: { Button } = {}
    local last_at: { [number]: { number } } = {}

    local function ask(text: string)
        if serving then
            local me = core.players()[1]
            if me then
                from_client(me, text)
            end
        else
            L.send(0, text)
        end
    end

    local function yaw_of(s: Seen, q: number): number
        return seat_yaw(s.facing, s.n, q)
    end

    local function view_seat(_s: Seen): number
        return if seat >= 0 then seat else 0
    end

    local function world_at(s: Seen, a: number, u: number, v: number): (number, number, number)
        return s.mx + u * math.cos(a) + v * math.sin(a), s.y + TOP, s.mz - u * math.sin(a) + v * math.cos(a)
    end

    local function get_up()
        sitting, seat = nil, -1
        core.fixed_view(0, 0, 0, 0, 0, 50, 0, 0.8)
        core.engine_hud(true)
        core.player_clip(core.players()[1] or 0, "")
    end

    local EYE_PITCH, EYE_FOV = 38, 70

    local function eye_view(_s: Seen): boolean
        return seat >= 0 and not above
    end

    local function eye_frame(s: Seen): ({ number }, { number }, { number }, { number })
        local a = yaw_of(s, seat)
        local sa, ca = math.sin(a), math.cos(a)
        local sp, cp = math.sin(math.rad(EYE_PITCH)), math.cos(math.rad(EYE_PITCH))
        local f = { -cp * sa, -sp, -cp * ca }
        local x, z = s.mx + SEAT_R * sa, s.mz + SEAT_R * ca
        local eye = { x - f[1] * 0.05, s.y + EYE_H - f[2] * 0.05, z - f[3] * 0.05 }
        return eye, { ca, 0, -sa }, { -sa * sp, cp, -ca * sp }, f
    end

    -- The camera as the view puts it, as a point on the felt looked at from a
    -- distance (the eye's: where its look meets the felt), and its angles.
    local function base_view(s: Seen): ({ number }, number, number, number, number)
        local yaw = -math.deg(yaw_of(s, view_seat(s)))
        if eye_view(s) then
            local eye, _, _, f = eye_frame(s)
            local cy = eye[2] - f[2] * 0.05
            local t = (cy - (s.y + TOP)) / -f[2]
            return { eye[1] + f[1] * (t - 0.05), s.y + TOP, eye[3] + f[3] * (t - 0.05) }, t, yaw, EYE_PITCH, EYE_FOV
        end
        local G = BY_ID[s.game]
        local near = if G then G.client.above else nil
        local toward = if near then near[2] else 0.2
        local ax, az = -math.sin(math.rad(yaw)) * toward, math.cos(math.rad(yaw)) * toward
        return { s.mx + ax, s.y + TOP, s.mz + az }, if near then near[1] else 2.1, yaw, if near then near[3] else 64, 0
    end

    -- Zoomed in with the wheel: the point looked at and from how far, the
    -- angles staying the view's. Nil: the view as it is.
    local zoom: { t: { number }, d: number }? = nil
    local ZOOM_STEP, ZOOM_MIN = 0.75, 0.2
    -- Leaning over the table with the middle button held: how far right (u)
    -- and forward (v), and where the cursor was when the button went down.
    local lean = { u = 0.0, v = 0.0 }
    local leaning: { x: number, y: number }? = nil

    -- The camera where the view, the zoom and the lean put it, getting
    -- there in `secs`.
    local function aim(s: Seen, secs: number)
        local bt, bd, yaw, pitch, fov = base_view(s)
        local z = zoom
        if z == nil and lean.u == 0 and lean.v == 0 then
            if eye_view(s) then   -- at the eye, as it sat
                local a = yaw_of(s, seat)
                core.fixed_view(s.mx + SEAT_R * math.sin(a), s.y + EYE_H, s.mz + SEAT_R * math.cos(a),
                                0.05, yaw, EYE_PITCH, EYE_FOV, secs)
            else
                core.fixed_view(bt[1], bt[2], bt[3], bd, yaw, pitch, fov, secs)
            end
            return
        end
        local t, d = if z then z.t else bt, if z then z.d else bd
        -- leaning forward the head goes out over the felt and looks down on it
        local a = math.rad(-yaw)
        local rx, rz, fx, fz = math.cos(a), -math.sin(a), -math.sin(a), -math.cos(a)
        core.fixed_view(t[1] + rx * lean.u + fx * lean.v, t[2], t[3] + rz * lean.u + fz * lean.v,
                        d * (1 - 0.35 * math.max(lean.v, 0)), yaw, math.min(pitch + 45 * math.max(lean.v, 0), 86), fov, secs)
    end

    -- One notch of the wheel: nearer to (or farther from) the felt under the
    -- cursor, which stays under it on the screen.
    local function zoom_by(s: Seen, inward: boolean)
        local ox, oy, oz, dx, dy, dz = core.cursor_ray()
        if ox == nil or dy >= -0.01 then
            return
        end
        local k = (s.y + TOP - oy) / dy
        local p = { math.clamp(ox + dx * k, s.mx - 1, s.mx + 1), s.y + TOP, math.clamp(oz + dz * k, s.mz - 1, s.mz + 1) }
        local bt, bd = base_view(s)
        local z = zoom
        local t, d = if z then z.t else bt, if z then z.d else bd
        local r = if inward then ZOOM_STEP else 1 / ZOOM_STEP
        if d * r < bd * ZOOM_MIN then
            return
        end
        if d * r >= bd * 0.999 then
            zoom = nil
        else
            zoom = { t = { p[1] + (t[1] - p[1]) * r, p[2], p[3] + (t[3] - p[3]) * r }, d = d * r }
        end
        aim(s, 0.15)
    end

    -- The middle button held: the cursor's way from where it went down is
    -- how far the head leans (up the screen: forward over the table).
    local function lean_to(s: Seen)
        local l = leaning
        local mx, my = core.hud.mouse()
        if l == nil or mx == nil or my == nil then
            return
        end
        local u = math.clamp((mx - l.x) * 1.4, -0.7, 0.7)
        local v = math.clamp((l.y - my) * 1.6, -0.15, 0.9)
        if math.abs(u - lean.u) + math.abs(v - lean.v) > 0.002 then
            lean.u, lean.v = u, v
            aim(s, 0.05)
        end
    end

    local function place_camera(s: Seen)
        zoom, leaning = nil, nil
        lean.u, lean.v = 0, 0
        aim(s, 1.2)
        core.engine_hud(false)
        core.player_clip(core.players()[1] or 0, if seat >= 0 then "cards" else "")
    end

    -- Where a seat's cards leave from and come to: its hands.
    local function grip_of(s: Seen, q: number): { number }
        local a = yaw_of(s, q)
        local fx, fz = -math.sin(a), -math.cos(a)
        return { s.mx - fx * (SEAT_R - GRIP_FWD), s.y + GRIP_UP, s.mz - fz * (SEAT_R - GRIP_FWD), a, 0, 0 }
    end

    local function sorted(G: any, h: { number })
        local sort = if G then G.client.sort else nil
        if sort ~= nil then
            (sort :: any)(h)
        else
            L.sort(h)
        end
    end

    -- The hand in the order its player left it: what is still there where it
    -- was, what came since on the right; a new deal, or more coming than
    -- staying, sorted again.
    local function arranged(G: any, was: Seen?, hand: { number }): { number }
        local here = {}
        for _, c in hand do
            here[c] = true
        end
        local out, had = {}, {}
        if was and was.phase == "play" and was.game == (if G then G.id else "") then
            for _, c in was.hand do
                if here[c] then
                    table.insert(out, c)
                    had[c] = true
                end
            end
        end
        if #out * 2 < #hand then
            sorted(G, hand)
            return hand
        end
        local new = {}
        for _, c in hand do
            if not had[c] then
                table.insert(new, c)
            end
        end
        sorted(G, new)
        for _, c in new do
            table.insert(out, c)
        end
        return out
    end

    heard = function(text: string)
        local w = string.split(text, " ")
        if w[1] == "s" then
            local key, facing, n, game, phase, me, names, rest =
                string.match(text, "^s (%S+) (%S+) (%S+) (%S+) (%S+) (%S+) (%S+) (.*)$")
            if key == nil or rest == nil or names == nil then
                return
            end
            local x, y, z = cell_of(key)
            local f = tonumber(facing) or 0
            local mx, mz = middle_of(x, z, f)
            local nm = string.split(names, "|")
            for i, k in nm do
                nm[i] = if k == "-" then "" else (string.gsub(k, "_", " "))
            end
            local ok, v = pcall(L.dec, rest)
            if not ok or type(v) ~= "table" then
                v = {}
            end
            local was = seen[key]
            local G = BY_ID[game or ""]
            local hand = if G and phase ~= "idle" then (G.client.hand(v) or {}) else {}
            local s: Seen = {
                key = key, x = x, y = y, z = z, mx = mx, mz = mz, facing = f, n = tonumber(n) or 4,
                game = if game == "-" then "" else game :: string, phase = phase :: string, me = tonumber(me) or -1,
                names = nm, v = v, hand = arranged(G, was, table.clone(hand)),
                counts = if G and phase ~= "idle" then (G.client.counts(v) or {}) else {},
                fly = if was then was.fly else {}, rest = if was then was.rest else {},
                rest_t = if was then was.rest_t else {}, loose = if was then was.loose else {},
                fresh = was ~= nil, src = nil,
            }
            if was and was.v and was.v.turn and was.v.turn >= 0 then
                s.src = grip_of(s, was.v.turn)
            end
            seen[key] = s
            if sitting == key then
                local still = {}
                for _, c in s.hand do
                    still[c] = true
                end
                for c in picked do
                    if not still[c] then
                        picked[c] = nil
                    end
                end
                if was and was.game ~= s.game and G then
                    above = G.client.from_above == true
                    place_camera(s)
                elseif was and was.n ~= s.n then
                    place_camera(s)
                end
            end
        elseif w[1] == "g" then
            seen[w[2]] = nil
            if sitting == w[2] then
                get_up()
            end
        elseif w[1] == "sit" then
            local s = seen[w[2]]
            if s == nil then
                return
            end
            sitting, seat, picked = w[2], tonumber(w[3]) or -1, {}
            local G = BY_ID[s.game]
            above = G ~= nil and G.client.from_above == true   -- a patience is better seen from above
            place_camera(s)
        elseif w[1] == "out" then
            get_up()
        elseif w[1] == "opt" then
            for i, o in OPTS do
                opt[o[1]] = tonumber(string.sub(w[2] or "", i, i)) or 1
            end
        end
    end

    if not serving then
        core.event.on("core:net_message", function(ev)
            local text = L.joined(0, ev.text :: string)
            if text then
                heard(text)
            end
        end)
    end

    local said_hi = false
    core.event.on("core:tick", function(ev)
        clock += ev.dt
        if said_hi then
            return
        end
        said_hi = if serving then core.players()[1] ~= nil else core.net.open() ~= nil
        if said_hi then
            ask("hi")
        end
    end)

    local MODELS: { [string]: number } = {}
    local function model(name: string): number
        local id = MODELS[name]
        if id == nil or id == 0 then
            id = core.model_id(name)
            MODELS[name] = id
        end
        return id
    end

    local function card_name(c: number): string
        return if c > 0 then `scala:c{L.face(c)}` else "scala:back"
    end

    -- A card drawn at pose `to`: flying there when it was elsewhere before
    -- this state, or comes from a hand.
    -- A card carried (dragged) is drawn where it is, never flying there.
    local function place(s: Seen, c: number, to: { number }, mark: boolean?, lift: boolean?, carried: boolean?)
        local name = card_name(c)
        if c > 0 then
            if carried then
                s.fly[c] = nil
                s.rest[c] = to
                s.loose[c] = true
            elseif s.loose[c] then
                -- let go: it flies to its place however near (none of the
                -- hand's rule against short hops), or it would jump there
                s.loose[c] = nil
                local r = s.rest[c]
                if r and math.abs(r[1] - to[1]) + math.abs(r[2] - to[2]) + math.abs(r[3] - to[3]) > 0.002 then
                    s.fly[c] = { from = r, t0 = clock, flip = false }
                end
            end
            if fly_time() == 0 then
                s.fly[c] = nil
            end
            local f = s.fly[c]
            local r = s.rest[c]
            -- a place the card left long ago (not drawn for a while: an old
            -- deal, back in the stock) is not where it comes from now
            local stale = r ~= nil and clock - (s.rest_t[c] or 0) > 0.5
            if f == nil and s.fresh and fly_time() > 0 then
                local far = r ~= nil and (math.abs(r[1] - to[1]) + math.abs(r[3] - to[3]) + math.abs(r[2] - to[2])) > 0.15
                -- (a hand closing up after a card left it is not a flight)
                if far and not stale then
                    f = { from = r :: { number }, t0 = clock, flip = false }
                elseif (r == nil or (stale and far)) and s.src then
                    f = { from = s.src :: { number }, t0 = clock, flip = true }
                end
                if f then
                    s.fly[c] = f
                end
            end
            if f then
                local t = (clock - f.t0) / fly_time()
                if t < 1 then
                    local e, o = math.max(t, 0) ^ 2 * (3 - 2 * math.max(t, 0)), f.from
                    local function ang(i: number): number
                        return o[i] + ((to[i] - o[i] + math.pi) % (2 * math.pi) - math.pi) * e
                    end
                    core.render.model(model(if f.flip and e < 0.5 then "scala:back" else name), o[1] + (to[1] - o[1]) * e,
                                      o[2] + (to[2] - o[2]) * e + math.sin(math.pi * math.max(t, 0)) * 0.06,
                                      o[3] + (to[3] - o[3]) * e, ang(4), 1, ang(5), ang(6))
                    return
                end
                s.fly[c] = nil
            end
            s.rest[c] = to
            s.rest_t[c] = clock
        end
        if lift then
            -- tilted up toward whoever is looking, whichever way the card lies
            core.render.model(model(name), to[1], to[2] + 0.08, to[3], yaw_of(s, view_seat(s)), 1.8, math.rad(40), 0)
        else
            if mark then   -- picked: up off the felt and a little larger
                core.render.model(model(name), to[1], to[2] + 0.015, to[3], to[4], 1.12, to[5], to[6])
            else
                core.render.model(model(name), to[1], to[2], to[3], to[4], 1, to[5], to[6])
            end
        end
    end

    local lifted: Hit? = nil

    -- A card lying in the frame turned a, at (u, v); what a click on it means.
    local function lie(s: Seen, c: number, a: number, u: number, v: number, layer: number, what: string?, mark: boolean?,
                       carried: boolean?)
        local x, y, z = world_at(s, a, u, v)
        y += 0.0004 + layer * 0.002
        local lift = false
        -- a card with nothing to click (hold'em's board, a trick) still rises
        -- under the cursor to be read: a "look" hit, which clicks pass over
        if what or c > 0 then
            local id = (what or "look") .. ":" .. c
            table.insert(hits, { x = x, z = z, a = a, w = CW, h = CH, what = id })
            local l = lifted
            lift = l ~= nil and l.what == id and c > 0
        end
        place(s, c, { x, y, z, a, 0, 0 }, mark, lift, carried)
    end

    -- A spot to click with nothing on it (an empty pile).
    local function spot(s: Seen, a: number, u: number, v: number, what: string, w: number?, h: number?)
        local x, _, z = world_at(s, a, u, v)
        table.insert(hits, { x = x, z = z, a = a, w = w or CW, h = h or CH, what = what })
    end

    local function fanned(k: number, i: number, g: { number }, r: { number }, w: { number }, n: { number },
                          lift: number): ({ number }, { number }, { number })
        local th = ((k + 1) / 2 - i) * math.min(0.17, 1.2 / math.max(k, 1))
        local c, sn = math.cos(th), math.sin(th)
        local h, cr, m = {}, {}, {}
        local d = CH * 0.5 + 0.015 + lift
        for j = 1, 3 do
            h[j] = w[j] * c - r[j] * sn
            cr[j] = r[j] * c + w[j] * sn
            m[j] = g[j] + h[j] * d + n[j] * 0.002 * i
        end
        return h, cr, m
    end

    local function cross(a: { number }, b: { number }): { number }
        return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] }
    end

    local function held(s: Seen, c: number, h: { number }, cr: { number }, n: { number }, m: { number })
        local to = { m[1], m[2], m[3], math.atan2(-h[1], -h[3]), math.asin(math.clamp(h[2], -1, 1)), math.atan2(cr[2], n[2]) }
        place(s, c, to)
        if c > 0 then
            last_at[c] = to
        end
    end

    local function own_fan(s: Seen): ({ number }, { number }, { number }, { number })
        local eye, right, up, f = eye_frame(s)
        local g = {}
        for j = 1, 3 do
            g[j] = eye[j] + right[j] * GRIP_EYE[1] + up[j] * GRIP_EYE[2] - f[j] * GRIP_EYE[3]
        end
        return g, right, up, { -f[1], -f[2], -f[3] }
    end

    local function their_fan(s: Seen, q: number, k: number)
        local a = yaw_of(s, q)
        local fx, fz = -math.sin(a), -math.cos(a)
        local x, z = s.mx - fx * SEAT_R, s.mz - fz * SEAT_R
        local g = { x + fx * GRIP_FWD, s.y + GRIP_UP, z + fz * GRIP_FWD }
        local back = 0.42
        local n = { -fx * math.cos(back), math.sin(back), -fz * math.cos(back) }
        local w = { fx * math.sin(back), math.cos(back), fz * math.sin(back) }
        local r = cross(w, n)
        for i = 1, k do
            local h, cr, m = fanned(k, i, g, r, w, n, 0)
            held(s, 0, h, cr, n, m)
        end
    end

    local HAND_V = 0.78
    local function hand_u(k: number, i: number, room: number): number
        local step = math.min(CW + 0.01, room / math.max(k - 1, 1))
        return (i - (k + 1) / 2) * step
    end

    local hover_i: number? = nil
    local dragged = false        -- the card pressed in the hand has been moved since
    local felt_held = false      -- the left button went down on the felt and is still down

    local function fan_lift(i: number, c: number): number
        if dragged and c == pressed then
            return 0.06
        end
        return (if picked[c] then 0.035 else 0) + (if i == hover_i then hover_rise() else 0)
    end

    local function hand_under(s: Seen): number?
        local ox, oy, oz, dx, dy, dz = core.cursor_ray()
        if ox == nil or oy == nil or oz == nil or dx == nil or dy == nil or dz == nil then
            return nil
        end
        local k = #s.hand
        if k == 0 then
            return nil
        end
        if eye_view(s) then
            local g, r, w, n = own_fan(s)
            local dn = dx * n[1] + dy * n[2] + dz * n[3]
            if math.abs(dn) < 1e-4 then
                return nil
            end
            local o, d = { ox, oy, oz }, { dx, dy, dz }
            local function on(h: { number }, cr: { number }, m: { number }): boolean
                local t = ((m[1] - o[1]) * n[1] + (m[2] - o[2]) * n[2] + (m[3] - o[3]) * n[3]) / dn
                local du, dv = 0, 0
                for j = 1, 3 do
                    local e = o[j] + d[j] * t - m[j]
                    du += e * cr[j]
                    dv += e * h[j]
                end
                return math.abs(du) < CW / 2 and math.abs(dv) < CH / 2 + 0.02
            end
            for j = k, 1, -1 do
                if on(fanned(k, j, g, r, w, n, fan_lift(j, s.hand[j]))) then
                    return j
                end
            end
            return nil
        end
        if math.abs(dy) < 1e-4 then
            return nil
        end
        local t = (s.y + TOP - oy) / dy
        local a = yaw_of(s, seat)
        local wx, wz = ox + dx * t - s.mx, oz + dz * t - s.mz
        local u = wx * math.cos(a) - wz * math.sin(a)
        local v = wx * math.sin(a) + wz * math.cos(a)
        for j = k, 1, -1 do
            local cv = HAND_V - (if picked[s.hand[j]] then 0.05 else 0)
            if math.abs(u - hand_u(k, j, 0.9)) < CW / 2 and math.abs(v - cv) < CH / 2 then
                return j
            end
        end
        return nil
    end

    local function felt_under(s: Seen, looking: boolean?): (string?, Hit?)
        local ox, oy, oz, dx, dy, dz = core.cursor_ray()
        if ox == nil or oy == nil or oz == nil or dx == nil or dy == nil or dz == nil or math.abs(dy) < 1e-4 then
            return nil, nil
        end
        local t = (s.y + TOP - oy) / dy
        if t <= 0 then
            return nil, nil
        end
        local wx, wz = ox + dx * t, oz + dz * t
        local l = lifted
        for i = #hits, 1, -1 do
            local hit = hits[i]
            if not looking and string.sub(hit.what, 1, 5) == "look:" then
                continue
            end
            local grow = if l and l.what == hit.what then 1.8 else 1
            local ex, ez = wx - hit.x, wz - hit.z
            local ca, sa = math.cos(hit.a), math.sin(hit.a)
            if math.abs(ex * ca - ez * sa) < hit.w / 2 * grow and math.abs(ex * sa + ez * ca) < hit.h / 2 * grow then
                return hit.what, hit
            end
        end
        local a = s.facing * math.pi / 2
        local u = (wx - s.mx) * math.cos(a) - (wz - s.mz) * math.sin(a)
        local v = (wx - s.mx) * math.sin(a) + (wz - s.mz) * math.cos(a)
        if math.abs(u) < 0.9 and math.abs(v) < 0.9 then
            return "felt", nil
        end
        return nil, nil
    end

    local function moving(s: Seen): boolean
        for _, f in s.fly do
            if clock - f.t0 < fly_time() + 0.1 then
                return true
            end
        end
        return false
    end

    local function picked_list(s: Seen): { number }
        local out = {}
        for _, c in s.hand do
            if picked[c] then
                table.insert(out, c)
            end
        end
        return out
    end

    local function who(s: Seen, q: number): string
        if q == seat then
            return "You"
        end
        local n = s.names[q + 1] or ""
        return if n == "" then `Seat {q + 1}` else n
    end

    -- What a game draws with: the table seen from this machine.
    local function context(s: Seen): any
        local D: any = {}
        D.s, D.seat, D.n, D.cw, D.ch, D.clock = s, seat, s.n, CW, CH, clock
        D.picked = picked
        D.view_yaw = yaw_of(s, view_seat(s))
        D.table_yaw = s.facing * math.pi / 2
        function D.yaw(q: number): number
            return yaw_of(s, q)
        end
        function D.at(a: number, u: number, v: number): (number, number, number)
            return world_at(s, a, u, v)
        end
        function D.lie(c: number, a: number, u: number, v: number, layer: number, what: string?, mark: boolean?)
            lie(s, c, a, u, v, layer, what, mark)
        end
        -- A card under the cursor (dragged, or just let go): no flight to it.
        function D.carry(c: number, a: number, u: number, v: number, layer: number)
            lie(s, c, a, u, v, layer, nil, nil, true)
        end
        -- Where the cards drawn next come from when new, instead of the hand
        -- of whoever moved (a stock); no a: they come from nowhere, appear.
        function D.source(a: number?, u: number?, v: number?)
            if a and u and v then
                local x, y, z = world_at(s, a, u, v)
                s.src = { x, y + 0.01, z, a, 0, 0 }
            else
                s.src = nil
            end
        end
        function D.spot(a: number, u: number, v: number, what: string, w: number?, h: number?)
            spot(s, a, u, v, what, w, h)
        end
        -- An empty place for a card: a dark patch to click.
        function D.place(a: number, u: number, v: number, what: string)
            spot(s, a, u, v, what)
            D.box(a, u, v, 0.0008, CW, CH, 15, 30, 70)
        end
        -- A box standing on the felt, w across the frame turned a and d along it
        -- (the engine's boxes are not turned: right for quarter turns).
        function D.box(a: number, u: number, v: number, h: number, w: number, d: number, r: number, g: number, b: number)
            local x, y, z = world_at(s, a, u, v)
            if math.abs(math.sin(a)) > 0.7 then
                w, d = d, w
            end
            core.render.box(x, y + h / 2, z, w, h, d, r, g, b, 255)
        end
        function D.text(text: string, a: number, u: number, v: number, size: number?, r: number?, g: number?, b: number?)
            local x, y, z = world_at(s, a, u, v)
            core.render.text(text, x, y + 0.06, z, a + math.pi, size or 0.04, r, g, b, 255)
        end
        function D.picked_list(): { number }
            return picked_list(s)
        end
        function D.who(q: number): string
            return who(s, q)
        end
        -- The hand shown and clicked, changed by the game (cards moved out of it on this machine).
        function D.set_hand(list: { number })
            local keep = {}
            for _, c in list do
                keep[c] = true
            end
            local out, had = {}, {}
            for _, c in s.hand do
                if keep[c] then
                    table.insert(out, c)
                    had[c] = true
                end
            end
            for _, c in list do
                if not had[c] then
                    table.insert(out, c)
                end
            end
            s.hand = out
        end
        function D.button(id: string, label: string)
            table.insert(buttons, { id = id, label = label, x = 0, y = 0, w = 0, h = 0 })
        end
        function D.notice(text: string)
            core.notice(core.players()[1] or 0, text)
        end
        -- (on the screen: only from a game's hud)
        -- Each seat's label where it sits as seen from here; `lit` the one whose turn it is.
        function D.labels(label: (number) -> string, lit: number?)
            local vs = view_seat(s)
            local asp = math.max(core.hud.aspect(), 0.1)
            for q = 0, s.n - 1 do
                local turn = (q - vs) * 2 * math.pi / s.n
                local x, y = 0.5 + math.sin(turn) * 0.62 / asp, 0.5 + math.cos(turn) * 0.29
                if eye_view(s) and q == vs then
                    x, y = 0.16, 0.9
                end
                local on = q == lit
                if core.hud.zoom then core.hud.zoom(x, y, core.hud.scale()) end
                core.hud.rect(x, y, 0.36, 0.045, 0, 0, 0, if on then 190 else 110)
                core.hud.text(x, y, label(q), 0.03, 1, 255, if on then 220 else 255, if on then 90 else 255, 255)
            end
        end
        -- The box top right: the game, and each seat's name over its score
        -- (apart, so that each is put in the player's language on its own).
        function D.scores(title: string, values: { any })
            local asp = math.max(core.hud.aspect(), 0.1)
            local sx = 1 - 0.53 / asp
            if core.hud.zoom then core.hud.zoom(1, 0, core.hud.scale()) end
            core.hud.rect(sx, 0.1, 1.0, 0.11, 0, 0, 0, 140)
            core.hud.text(sx, 0.068, title, 0.028)
            local n = #values
            for i, v in values do
                local x = sx + ((i - 0.5) / n - 0.5) * 0.9 / asp
                core.hud.text(x, 0.102, v[1], 0.022, 1, 200, 200, 200, 255)
                core.hud.text(x, 0.13, tostring(v[2]), 0.024, 1, 255, 240, 200, 255)
            end
        end
        -- Every seat's name and that number, for D.scores.
        function D.each(value: (number) -> any): { any }
            local out = {}
            for q = 0, s.n - 1 do
                table.insert(out, { who(s, q), value(q) })
            end
            return out
        end
        -- Lines in the middle of the screen: what a hand made.
        function D.summary(lines: { string })
            for i, l in lines do
                if core.hud.zoom then core.hud.zoom(0.5, 0.4, core.hud.scale()) end
                local y = 0.4 + (i - 1) * 0.055
                core.hud.rect(0.5, y, 1.2, 0.05, 0, 0, 0, 170)
                core.hud.text(0.5, y, l, 0.032)
            end
        end
        D.eye = eye_view(s)
        D.held = felt_held
        -- Where the cursor meets the felt, in the frame turned a, or nil.
        -- Where the cursor points in the frame turned a: on the felt, or at the
        -- height of a card lying at `layer` (one dragged there stays under it).
        function D.cursor(a: number, layer: number?): (number?, number?)
            local ox, oy, oz, dx, dy, dz = core.cursor_ray()
            if ox == nil or oy == nil or oz == nil or dx == nil or dy == nil or dz == nil or math.abs(dy) < 1e-4 then
                return nil, nil
            end
            local h = if layer then 0.0004 + layer * 0.002 else 0
            local t = (s.y + TOP + h - oy) / dy
            if t <= 0 then
                return nil, nil
            end
            local wx, wz = ox + dx * t - s.mx, oz + dz * t - s.mz
            return wx * math.cos(a) - wz * math.sin(a), wx * math.sin(a) + wz * math.cos(a)
        end
        return D
    end

    local function hud_buttons(high: boolean)
        -- Not zoomed: the cursor finds them where they are drawn.
        if core.hud.zoom then core.hud.zoom() end
        local asp = core.hud.aspect()
        if asp <= 0 or #buttons == 0 then
            return
        end
        -- (a rect's width is in heights of the screen, its x in widths)
        local w, h, gap = 0.26, 0.05, 0.008
        local ww = w / asp
        local total = #buttons * ww + (#buttons - 1) * gap
        local mx, my = core.hud.mouse()
        for i, b in buttons do
            if true then   -- a column bottom right, clear of the hand and the labels in both views
                b.x, b.y, b.w, b.h = 1 - ww / 2 - 0.015, 0.6 + (i - 1) * (h + 0.012), ww, h
            else
                b.x, b.y, b.w, b.h = 0.5 - total / 2 + (i - 1) * (ww + gap) + ww / 2, 0.69, ww, h
            end
            local over = mx ~= nil and my ~= nil and math.abs(mx - b.x) < ww / 2 and math.abs(my - b.y) < h / 2
            core.hud.rect(b.x, b.y, w, h, if over then 70 else 30, if over then 70 else 40, if over then 40 else 60, 220)
            core.hud.text(b.x, b.y, b.label, 0.026, 1, 255, 240, 200, 255)
        end
    end

    local function button_under(): string?
        local mx, my = core.hud.mouse()
        if mx == nil or my == nil then
            return nil
        end
        for _, b in buttons do
            if math.abs(mx - b.x) < b.w / 2 and math.abs(my - b.y) < b.h / 2 then
                return b.id
            end
        end
        return nil
    end

    core.event.on("core:input", function(ev)
        if sitting == nil then
            return
        end
        local s = seen[sitting]
        if s == nil then
            return
        end
        local G = BY_ID[s.game]
        local a = ev.action
        if a == "key_french:lean" then
            local mx, my = core.hud.mouse()
            if mx and my then
                leaning = { x = mx, y = my }
            end
        elseif a == "key_french:lean_up" then
            if leaning then   -- back in the chair
                leaning = nil
                lean.u, lean.v = 0, 0
                aim(s, 0.3)
            end
        elseif a == "key_v" and seat >= 0 then
            above = not above
            place_camera(s)
        elseif a == "wheel_up" or a == "wheel_down" then
            zoom_by(s, a == "wheel_up")
        elseif a == "mouse_right" then
            ev.cancel = true
            ask(`menu {sitting}`)
        elseif a == "mouse_left_up" then
            local held_felt = felt_held
            felt_held = false
            if held_felt and G and G.client.release ~= nil and seat >= 0 then
                local what = felt_under(s)
                local words = (G.client.release :: any)(context(s), s.v, what or "")
                if words then
                    ask(`act {sitting} {words}`)
                end
            end
            local c = pressed
            local was_dragged = dragged
            pressed, dragged = nil, false
            if c == nil or seat < 0 then
                return
            end
            local from, to = table.find(s.hand, c), hand_under(s)
            if from == nil or was_dragged then   -- dragged: already where it was let go
                return
            end
            if to == from then
                local pick = if G then G.client.pick else nil
                if pick ~= nil then
                    local words = (pick :: any)(context(s), s.v, c)
                    if words then
                        ask(`act {sitting} {words}`)
                    end
                else
                    picked[c] = if picked[c] then nil else true
                end
            elseif to then
                table.remove(s.hand, from)
                table.insert(s.hand, to, c)
            end
        elseif a == "mouse_left" then
            ev.cancel = true
            if seat < 0 or G == nil or moving(s) then
                return
            end
            local b = button_under()
            if b then
                local words = G.client.button(context(s), s.v, b)
                if words then
                    ask(`act {sitting} {words}`)
                end
                return
            end
            if s.phase == "hand" or s.phase == "match" then
                ask(`new {sitting}`)
                return
            end
            local i = hand_under(s)
            if i then
                pressed = s.hand[i]
                return
            end
            local what = felt_under(s)
            if what == nil then
                return
            end
            felt_held = true
            local words = G.client.click(context(s), s.v, what)
            if words then
                ask(`act {sitting} {words}`)
            end
        end
    end)

    -- The middle button leans over the table (movable in Options > Controls).
    core.register_key("french:lean", "MOUSE3", "Lean over the card table")

    core.render.pass("french:table", 100, function()
        local me = core.players()[1]
        if me == nil then
            return
        end
        if leaning and sitting and seen[sitting] then
            lean_to(seen[sitting])
        end
        local px, py, pz = core.player_pos(me)
        if px == nil then
            return
        end
        hits = {}
        for key, s in seen do
            local G = BY_ID[s.game]
            if G == nil or s.phase == "idle" or math.abs(s.mx - px) > 32 or math.abs(s.mz - pz) > 32 or math.abs(s.y - py) > 32 then
                continue
            end
            local here = key == sitting and seat >= 0
            if here then
                hover_i = if moving(s) then nil else hand_under(s)
                -- a card held down follows the cursor along the hand, the others making room
                local c = pressed
                local h = hover_i
                if c ~= nil and h ~= nil and s.hand[h] ~= c and opt_on("drag") then
                    local from = table.find(s.hand, c)
                    if from then
                        table.remove(s.hand, from)
                        table.insert(s.hand, h, c)
                        dragged = true
                    end
                end
            end
            -- the hands: this one held up (or on the felt from above), the
            -- others held up by somebody or lying before an empty seat
            for q = 0, s.n - 1 do
                local k = s.counts[q + 1] or 0
                if here and q == seat then
                    if eye_view(s) then
                        local g, r, w, n = own_fan(s)
                        for i, c in s.hand do
                            local h, cr, m = fanned(#s.hand, i, g, r, w, n, fan_lift(i, c))
                            held(s, c, h, cr, n, m)
                        end
                    else
                        for i, c in s.hand do
                            local u = hand_u(#s.hand, i, 0.9)
                            local v = HAND_V - (if picked[c] then 0.05 else 0) - (if i == hover_i then hover_rise() else 0)
                                - (if dragged and c == pressed then 0.06 else 0)
                            lie(s, c, yaw_of(s, q), u, v, i)
                        end
                    end
                elseif k > 0 and (s.names[q + 1] or "") ~= "" then
                    their_fan(s, q, k)
                else
                    for i = 1, k do
                        lie(s, 0, yaw_of(s, q), hand_u(k, i, 0.9), 0.8, i)
                    end
                end
            end
            G.client.draw(context(s), s.v)
            s.fresh = false
            if here then
                local what, hit = felt_under(s, true)
                -- (not while the button is held: a card being dragged goes over the others)
                lifted = if what and what ~= "felt" and not moving(s) and hover_i == nil and not felt_held and zoom == nil
                         and not G.client.flat and opt_on("felt") then hit else nil
            end
        end
    end)

    core.hud.pass("french:status", 100, function()
        buttons = {}
        local s = if sitting then seen[sitting] else nil
        if s == nil then
            return
        end
        local G = BY_ID[s.game]
        if G == nil or s.phase == "idle" then
            if core.hud.zoom then core.hud.zoom(0.5, 1, core.hud.scale()) end
            core.hud.rect(0.5, 0.875, 1.0, 0.065, 0, 0, 0, 150)
            core.hud.text(0.5, 0.875, "Right click: choose a game", 0.032)
            core.hud.text(0.5, 0.94, "French card table   --   right click: menu, get up", 0.028, 1, 230, 230, 230, 255)
            return
        end
        local D = context(s)
        local line, hint = G.client.hud(D, s.v)
        if s.phase == "hand" or s.phase == "match" then
            buttons = {}
            hint = if s.phase == "match" then "Click: another match" else "Click: the next hand"
        end
        if seat < 0 then
            buttons = {}
            hint = "Watching -- right click: get up"
        end
        local ev = eye_view(s)
        hud_buttons(ev)
        -- the card under the cursor, by name
        local named: string? = nil
        if not opt_on("name") then
            named = nil
        elseif seat >= 0 and hover_i and s.hand[hover_i] then
            named = L.name_of(s.hand[hover_i])
        else
            local l = lifted
            local c = if l then tonumber(string.match(l.what, ":(%d+)$") or "") else nil
            if c and c > 0 then
                named = L.name_of(c)
            end
        end
        if named then
            local nx, ny = if ev then 0.5 else 0.77, if ev then 0.885 else 0.805
            if core.hud.zoom then core.hud.zoom(nx, ny, core.hud.scale()) end
            core.hud.rect(nx, ny, 0.4, 0.05, 0, 0, 0, 170)
            core.hud.text(nx, ny, named, 0.034, 1, 255, 235, 150, 255)
        end
        local ly = if ev then 0.3 else 0.875
        if line and line ~= "" then
            if core.hud.zoom then core.hud.zoom(0.5, ly, core.hud.scale()) end
            core.hud.rect(0.5, ly, 1.3, 0.065, 0, 0, 0, 150)
            core.hud.text(0.5, ly, line, 0.032)
        end
        local h = hint or "right click: menu"
        if ev then
            if core.hud.zoom then core.hud.zoom(0.74, 0.95, core.hud.scale()) end
            core.hud.text(0.74, 0.95, `{h}   --   V: from above   --   wheel: zoom, middle button: lean`, 0.022, 1, 230, 230, 230, 255)
        else
            if core.hud.zoom then core.hud.zoom(0.5, 0.94, core.hud.scale()) end
            core.hud.text(0.5, 0.94, if seat >= 0 then `{h}   --   V: in hand   --   wheel: zoom, middle button: lean` else h, 0.028, 1, 230, 230, 230, 255)
        end
    end)
end
