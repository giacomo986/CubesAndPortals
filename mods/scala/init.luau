--!strict
-- scala: scala quaranta on its own table, two cells by two, with two French
-- decks and four jokers (108 cards), for two, three or four.
--
-- The table is put down like a bed: the cell clicked, the one behind it, the
-- one to its right and the one between; broken anywhere, it all goes and
-- gives one table. Right click on it and you sit, as at mods/cards' table:
-- the body at the seat holding its cards up (the robot's clip "cards"), the
-- camera its eye with the cursor free, V the view from above. A seat nobody
-- sits in is played by the table.
--
-- The game. Thirteen cards each, one turned up to start the discards. On
-- your turn you draw -- the top of the stock, or the top discard -- then lay
-- down what you can, and end by discarding one card.
--   Melds   a set: three or four of a rank, all different suits; a run: three
--           or more of a suit in a row, the ace below the two or above the
--           king, never both. A joker stands in for any card; a meld needs
--           two real cards at least.
--   Opening the first melds you lay down must be worth 40 together, in one
--           turn (ace 11, or 1 below a two; figures 10; a joker what it
--           stands for). Until you open you may not add to the melds on the
--           table, and the top discard is yours only if you open with it.
--   Adding  once open, cards go onto any meld; a card a joker stands for
--           takes its place, and the joker comes to your hand.
--   Closing you close when your last card is discarded (a meld may never
--           take your last card). Everybody else scores what is left in
--           their hand: ace 11, figures 10, joker 25, the others their
--           number -- 100 for whoever had not opened. At 101 you are out;
--           the last one in wins.
--
-- Clicks: a card of your hand picks it up or puts it back; then the felt lays
-- the cards picked as a new meld, a meld adds them to it, the discards
-- discard the one card picked. On your draw, the stock or the discards.
--
-- The SERVER deals, keeps every hand and decides everything, kept across a
-- restart; a player's machine is told the table and its own hand only. Faces
-- from tools/make_scala_cards.py, models from tools/make_scala_models.py.

local side    = core.side()
local serving = side ~= "client"
local drawing = side ~= "server"

local TOP = 0.775
local CW, CH = 0.1, 0.16
local SEAT_R = 1.35          -- a seated body from the table's middle
local GRIP_FWD, GRIP_UP = 0.35, 1.07
local GRIP_EYE = { 0.0, -0.22, -0.36 }
local EYE_H = 1.5
local STOCK_U = 0.11         -- the stock at -STOCK_U, the discards at +STOCK_U (tools/make_scala_models.py)
local OPEN_AT, OUT_AT = 40, 101

-- Each player's own ways at the table (menu > Options), kept by the server
-- under their name and told to their machine as "opt" and one digit each, the
-- value's place from 1. The first value is the default. As mods/french's.
-- (lang: the labels and values are drawn as "{}: {}", each in it.txt/pt.txt)
local OPTS: { { any } } = {
    { "hand", "Card under the cursor rises, in the hand", { "on", "off" } },
    { "rise", "How much it rises in the hand", { "a little", "a lot" } },
    { "felt", "Card under the cursor rises, on the table", { "on", "off" } },
    { "name", "Name of the card under the cursor", { "on", "off" } },
    { "fly", "Cards flying", { "normal", "fast", "slow", "off" } },
    { "drag", "Drag cards in the hand", { "on", "off" } },
}

-- ===================================================================== cards
-- 1..104 the two decks, (deck * 52) + suit * 13 + rank, suits hearts,
-- diamonds, clubs, spades, rank 1 the ace .. 13 the king; 105..108 jokers.

local function joker(c: number): boolean
    return c > 104
end

local function face(c: number): number
    return if c > 104 then 53 else (c - 1) % 52 + 1
end

local function suit(c: number): number
    return ((c - 1) % 52) // 13
end

local function rank(c: number): number
    return (c - 1) % 13 + 1
end

local SUIT_NAME = { [0] = "hearts", "diamonds", "clubs", "spades" }
local RANK_NAME = { "ace", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "jack", "queen", "king" }

local function name_of(c: number): string
    return if joker(c) then "joker" else `{RANK_NAME[rank(c)]} of {SUIT_NAME[suit(c)]}`
end

-- What a card left in the hand costs at the count.
local function points(c: number): number
    if joker(c) then
        return 25
    end
    local r = rank(c)
    return if r == 1 then 11 elseif r >= 10 then 10 else r
end

-- What the card at place p of a run is worth: 1 the ace below, 14 above.
local function place_value(p: number): number
    return if p == 14 then 11 elseif p == 1 then 1 elseif p >= 10 then 10 else p
end

-- Cards as a meld: in the order they lie, where a run starts (0 a set) and
-- what they are worth; nil if they are no meld.
local function validate(cards: { number }): ({ number }?, number, number)
    if #cards < 3 then
        return nil, 0, 0
    end
    local nat, jok = {}, {}
    for _, c in cards do
        table.insert(if joker(c) then jok else nat, c)
    end
    if #nat < 2 then
        return nil, 0, 0
    end
    local r0, s0 = rank(nat[1]), suit(nat[1])
    local same_rank, same_suit = true, true
    for _, c in nat do
        same_rank = same_rank and rank(c) == r0
        same_suit = same_suit and suit(c) == s0
    end
    if same_rank then
        if #cards > 4 then
            return nil, 0, 0
        end
        local seen = {}
        for _, c in nat do
            if seen[suit(c)] then
                return nil, 0, 0
            end
            seen[suit(c)] = true
        end
        table.sort(nat, function(a, b)
            return suit(a) < suit(b)
        end)
        for _, j in jok do
            table.insert(nat, j)
        end
        return nat, 0, #cards * (if r0 == 1 then 11 else math.min(r0, 10))
    end
    if not same_suit then
        return nil, 0, 0
    end
    for _, high in { false, true } do
        local at: { [number]: number } = {}
        local lo, hi, ok = 99, 0, true
        for _, c in nat do
            local p = if rank(c) == 1 and high then 14 else rank(c)
            ok = ok and at[p] == nil
            at[p] = c
            lo, hi = math.min(lo, p), math.max(hi, p)
        end
        local gaps = hi - lo + 1 - #nat
        if ok and gaps <= #jok then
            local extra = #jok - gaps
            local up = math.min(extra, (if high then 14 else 13) - hi)
            local start = lo - (extra - up)
            if start >= (if high then 2 else 1) then
                local out, pts, j = {}, 0, 1
                for p = start, hi + up do
                    if at[p] then
                        table.insert(out, at[p])
                    else
                        table.insert(out, jok[j])
                        j += 1
                    end
                    pts += place_value(p)
                end
                return out, start, pts
            end
        end
    end
    return nil, 0, 0
end

-- A meld on the table is { start, cards... }.
local function as_meld(cards: { number }): { number }?
    local o, st = validate(cards)
    if o == nil then
        return nil
    end
    local m = { st }
    for _, c in o do
        table.insert(m, c)
    end
    return m
end

-- The place in meld m of the joker card c stands for, or nil.
local function stand_in(m: { number }, c: number): number?
    if joker(c) then
        return nil
    end
    local r, s, has = 0, -1, {}
    for i = 2, #m do
        if not joker(m[i]) then
            r, s = rank(m[i]), suit(m[i])
            has[suit(m[i])] = true
        end
    end
    for i = 2, #m do
        if joker(m[i]) then
            if m[1] == 0 then
                if rank(c) == r and not has[suit(c)] then
                    return i
                end
            else
                local p = m[1] + i - 2
                if suit(c) == s and (if p == 14 then 1 else p) == rank(c) then
                    return i
                end
            end
        end
    end
    return nil
end

-- Meld m with `add` put on it, or nil; and the joker a single card freed (0 none).
local function attached(m: { number }, add: { number }): ({ number }?, number)
    if #add == 1 then
        local i = stand_in(m, add[1])
        if i then
            local cards = { table.unpack(m, 2) }
            local j = cards[i - 1]
            cards[i - 1] = add[1]
            if m[1] ~= 0 then
                local out = table.clone(m)
                out[i] = add[1]
                return out, j
            end
            return as_meld(cards), j
        end
    end
    local all = { table.unpack(m, 2) }
    for _, c in add do
        table.insert(all, c)
    end
    return as_meld(all), 0
end

-- The melds a hand holds, found greedily (runs, then sets, then a joker to a
-- near one), and what they are worth together.
local function find_melds(hand: { number }): ({ { number } }, number)
    local left = table.clone(hand)
    local out, total = {}, 0
    local function take(cards: { number }): boolean
        local o, st, pts = validate(cards)
        if o == nil then
            return false
        end
        for _, c in cards do
            table.remove(left, table.find(left, c) :: number)
        end
        local m = { st }
        for _, c in o do
            table.insert(m, c)
        end
        table.insert(out, m)
        total += pts
        return true
    end
    local found = true
    while found do
        found = false
        for s = 0, 3 do
            local at: { [number]: number } = {}
            for _, c in left do
                if not joker(c) and suit(c) == s then
                    at[rank(c)] = c
                end
            end
            at[14] = at[1]
            local p = 1
            while p <= 14 and not found do
                if at[p] then
                    local q = p
                    while q < 14 and at[q + 1] and q - p < 12 do
                        q += 1
                    end
                    if q - p >= 2 then
                        local run = {}
                        for k = p, q do
                            table.insert(run, at[k])
                        end
                        found = take(run)
                    end
                    p = q + 1
                else
                    p += 1
                end
            end
            if found then
                break
            end
        end
    end
    for r = 1, 13 do
        local by: { [number]: number } = {}
        for _, c in left do
            if not joker(c) and rank(c) == r and by[suit(c)] == nil then
                by[suit(c)] = c
            end
        end
        local set = {}
        for s = 0, 3 do
            if by[s] then
                table.insert(set, by[s])
            end
        end
        if #set >= 3 then
            take(set)
        end
    end
    local jokers = {}
    for _, c in left do
        if joker(c) then
            table.insert(jokers, c)
        end
    end
    for _, j in jokers do
        local best, bp = nil, 0
        for a = 1, #left do
            for b = a + 1, #left do
                local x, y = left[a], left[b]
                if not joker(x) and not joker(y) then
                    local o, _, pts = validate({ x, y, j })
                    if o and pts > bp then
                        best, bp = { x, y, j }, pts
                    end
                end
            end
        end
        if best then
            take(best)
        end
    end
    return out, total
end

local function csv(list: { number }): string
    return if #list == 0 then "-" else table.concat(list, ",")
end

local function uncsv(s: string?, sep: string?): { number }
    local out = {}
    if s == nil or s == "-" or s == "" then
        return out
    end
    for _, w in string.split(s, sep or ",") do
        local n = tonumber(w)
        if n then
            table.insert(out, n)
        end
    end
    return out
end

local function key_of(x: number, y: number, z: number): string
    return `{x},{y},{z}`
end

local function cell_of(key: string): (number, number, number)
    local w = string.split(key, ",")
    return tonumber(w[1]) or 0, tonumber(w[2]) or 0, tonumber(w[3]) or 0
end

-- The way behind a cell turned `facing` (away from whoever put it down), and its right.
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
    return facing * math.pi / 2 + q * 2 * math.pi / n
end

local function word(s: string): string
    local w = string.gsub(s, "[%s_|~]", "_")
    return if w == "" then "-" else w
end

-- One message carries 512 bytes at most (net::kMaxWireModText), and a full
-- table says more: a long text goes in pieces, each but the last begun with
-- "~" (nothing sent begins so: names lose their "~" in word()).
local PIECE = 500
local function send(player: number, text: string)
    while #text > PIECE do
        core.net.send(player, "~" .. string.sub(text, 1, PIECE - 1))
        text = string.sub(text, PIECE)
    end
    core.net.send(player, text)
end
local pieces: { [number]: string } = {}
local function joined(from: number, text: string): string?
    if string.sub(text, 1, 1) == "~" then
        pieces[from] = (pieces[from] or "") .. string.sub(text, 2)
        return nil
    end
    local whole = (pieces[from] or "") .. text
    pieces[from] = nil
    return whole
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
    local TABLE = node("scala:table", "table.gltf")
    core.register_model("scala:table_held", "table_held.gltf")   -- the table, small (tools/make_held_models.py)
    local PART = node("scala:table_part", "part.gltf")
    core.node_drop(PART, TABLE)
    for n = 1, 53 do
        core.register_model(`scala:c{n}`, `card{n}.gltf`)
    end
    core.register_model("scala:back", "back.gltf")
    core.recipe_shaped("scala:table", 1,
        "timber:planks timber:planks timber:planks",
        "timber:planks timber:planks timber:planks",
        "timber:stick  -             timber:stick")

    local BOT_WAIT = 1.0

    type Table = {
        facing: number,
        n: number,
        humans: { [number]: number },
        phase: string,             -- "idle", "draw", "meld" (drawn: lay down, add, discard), "hand", "match"
        hands: { [number]: { number } },
        stock: { number },
        pile: { number },          -- the discards, the top last
        melds: { { number } },
        owners: { number },        -- who laid each meld down, by its index: it lies on that side
        opened: { [number]: boolean },
        freshn: number,            -- the last melds, laid this turn by somebody not yet open
        freshpts: number,
        took: number,              -- the discard taken this turn, 0 none
        score: { [number]: number },
        out: { [number]: boolean },
        turn: number,
        dealer: number,
        sum: { number },           -- the last count, by seat
        closer: number,
        shuffles: number,          -- times the stock ran out this hand: at the third nobody closes
        timer: number,
    }
    local tables: { [string]: Table } = {}
    local menu_of: { [number]: string } = {}

    local function per(n: number, v: any): { [number]: any }
        local t = {}
        for i = 0, n - 1 do
            t[i] = if type(v) == "table" then {} else v
        end
        return t
    end

    local function fresh(facing: number): Table
        return { facing = facing, n = 4, humans = {}, phase = "idle", hands = per(4, {}), stock = {}, pile = {},
                 melds = {}, owners = {}, opened = {}, freshn = 0, freshpts = 0, took = 0, score = per(4, 0), out = {},
                 turn = 0, dealer = 0, sum = {}, closer = -1, shuffles = 0, timer = 0 }
    end

    local function seat_of(T: Table, p: number): number
        for s, q in T.humans do
            if q == p then
                return s
            end
        end
        return -1
    end

    local function seat_spot(key: string, T: Table, n: number, q: number): (number, number, number, number)
        local x, y, z = cell_of(key)
        local mx, mz = middle_of(x, z, T.facing)
        local a = seat_yaw(T.facing, n, q)
        return mx + SEAT_R * math.sin(a), y, mz + SEAT_R * math.cos(a), a
    end

    local function seat_free(key: string, T: Table, n: number, q: number): boolean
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
            send(player, text)
        end
    end

    -- The next seat still in.
    local function nxt(T: Table, s: number): number
        for k = 1, T.n do
            local q = (s + k) % T.n
            if not T.out[q] then
                return q
            end
        end
        return s
    end

    local function still_in(T: Table): number
        local k = 0
        for q = 0, T.n - 1 do
            k += if T.out[q] then 0 else 1
        end
        return k
    end

    -- ------------------------------------------------------------ keeping

    local function enc(v: any): string
        local t = type(v)
        if t == "number" then
            return tostring(v)
        elseif t == "boolean" then
            return if v then "T" else "F"
        elseif t == "string" then
            return "'" .. v
        end
        local parts = {}
        for k, x in v do
            table.insert(parts, `{enc(k)}={enc(x)}`)
        end
        return "{" .. table.concat(parts, ",") .. "}"
    end

    local function dec(s: string): any
        local i = 1
        local function read(): any
            local ch = string.sub(s, i, i)
            if ch == "{" then
                i += 1
                local t = {}
                while string.sub(s, i, i) ~= "}" and i <= #s do
                    local k = read()
                    i += 1
                    t[k] = read()
                    if string.sub(s, i, i) == "," then
                        i += 1
                    end
                end
                i += 1
                return t
            end
            local j = i
            while i <= #s and not string.find(",=}", string.sub(s, i, i), 1, true) do
                i += 1
            end
            local w = string.sub(s, j, i - 1)
            if w == "T" or w == "F" then
                return w == "T"
            elseif string.sub(w, 1, 1) == "'" then
                return string.sub(w, 2)
            end
            return tonumber(w) or 0
        end
        return read()
    end

    local function keep_one(key: string, T: Table)
        local saved = {}
        for k, v in T :: any do
            if k ~= "humans" and k ~= "timer" then
                saved[k] = v
            end
        end
        core.storage_set("t" .. key, enc(saved))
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
            local s = core.storage_get("t" .. key)
            if key ~= "" and s ~= "" then
                local ok, saved = pcall(dec, s)
                if ok and type(saved) == "table" then
                    local T = fresh(0)
                    for k, v in saved do
                        (T :: any)[k] = v
                    end
                    T.humans, T.timer = {}, BOT_WAIT
                    tables[key] = T
                end
            end
        end
    end)

    -- ------------------------------------------------------------ telling

    -- Who laid each meld, "-" for one laid before this was kept (a table from an older save).
    local function owners_of(T: Table): string
        local out = {}
        for i = 1, #T.melds do
            table.insert(out, if T.owners and T.owners[i] then tostring(T.owners[i]) else "-1")
        end
        return if #out == 0 then "-" else table.concat(out, ",")
    end

    local function line_for(key: string, T: Table, p: number): string
        local me = seat_of(T, p)
        local counts, names, score = {}, {}, {}
        local opened, out = 0, 0
        for s = 0, T.n - 1 do
            table.insert(counts, #T.hands[s])
            table.insert(score, T.score[s] or 0)
            local h = T.humans[s]
            table.insert(names, if h then word(core.player_name(h)) else "-")
            opened += if T.opened[s] then bit32.lshift(1, s) else 0
            out += if T.out[s] then bit32.lshift(1, s) else 0
        end
        local melds = {}
        for _, m in T.melds do
            table.insert(melds, table.concat(m, "."))
        end
        return `s {key} {T.facing} {T.n} {T.phase} {T.turn} {T.dealer} {me} `
            .. `{if me >= 0 then csv(T.hands[me]) else "-"} {csv(counts)} {if #melds == 0 then "-" else table.concat(melds, ",")} `
            .. `{#T.stock} {T.pile[#T.pile] or 0} {#T.pile} {opened} {T.freshn} {T.freshpts} {T.took} `
            .. `{csv(score)} {out} {table.concat(names, "|")} {csv(T.sum)} {T.closer} {owners_of(T)}`
    end

    local function everybody(key: string, T: Table)
        keep_one(key, T)
        if drawing then
            local me = core.players()[1]
            if me then
                heard(line_for(key, T, me))
            end
        else
            for _, p in core.players() do
                send(p, line_for(key, T, p))
            end
        end
    end

    -- ------------------------------------------------------------ the game

    local function shuffle(d: { number })
        for i = #d, 2, -1 do
            local j = math.random(i)
            d[i], d[j] = d[j], d[i]
        end
    end

    local function to_turn(T: Table, s: number)
        T.turn, T.timer = s, BOT_WAIT
    end

    local function deal(T: Table)
        local deck = {}
        for i = 1, 108 do
            deck[i] = i
        end
        shuffle(deck)
        T.hands, T.melds, T.owners, T.opened, T.sum, T.closer = per(T.n, {}), {}, {}, {}, {}, -1
        T.freshn, T.freshpts, T.took, T.shuffles = 0, 0, 0, 0
        local s = nxt(T, T.dealer)
        for _ = 1, 13 * still_in(T) do
            table.insert(T.hands[s], table.remove(deck) :: number)
            s = nxt(T, s)
        end
        T.pile = { table.remove(deck) :: number }
        T.stock = deck
        T.phase = "draw"
        to_turn(T, nxt(T, T.dealer))
    end

    local function holds(T: Table, s: number, cards: { number }): boolean
        local seen = {}
        for _, c in cards do
            if seen[c] or not table.find(T.hands[s], c) then
                return false
            end
            seen[c] = true
        end
        return #cards > 0
    end

    local function drop(T: Table, s: number, cards: { number })
        for _, c in cards do
            table.remove(T.hands[s], table.find(T.hands[s], c) :: number)
        end
    end

    local function end_hand(T: Table)
        T.sum = {}
        for q = 0, T.n - 1 do
            local pen = 0
            if not T.out[q] and q ~= T.closer then
                if T.opened[q] then
                    for _, c in T.hands[q] do
                        pen += points(c)
                    end
                else
                    pen = 100
                end
                T.score[q] += pen
                if T.score[q] >= OUT_AT then
                    T.out[q] = true
                end
            end
            table.insert(T.sum, pen)
        end
        T.phase = if still_in(T) <= 1 then "match" else "hand"
        core.log(`scala: hand closed by seat {T.closer}, penalties {csv(T.sum)}`)
    end

    local function draw(T: Table, s: number, from: string): string?
        if T.phase ~= "draw" or T.turn ~= s then
            return "Not your draw"
        end
        if from == "P" then
            local c = table.remove(T.pile)
            if c == nil then
                return "No discard to take"
            end
            T.took = c
            table.insert(T.hands[s], c)
        else
            if #T.stock == 0 then   -- the discards but the top, shuffled, are the stock again
                -- Three times and the hand is over, closed by nobody: two left
                -- holding a joker each, by melds that take nothing more, would
                -- draw and discard for ever.
                T.shuffles += 1
                if T.shuffles >= 3 then
                    T.closer = -1
                    end_hand(T)
                    return nil
                end
                local top = table.remove(T.pile)
                T.stock, T.pile = T.pile, { top :: number }
                shuffle(T.stock)
            end
            local c = table.remove(T.stock)
            if c == nil then
                return "The stock is empty"
            end
            table.insert(T.hands[s], c)
        end
        T.phase = "meld"
        return nil
    end

    local function meld(T: Table, s: number, cards: { number }): string?
        if T.phase ~= "meld" or T.turn ~= s then
            return "Draw first"
        end
        if not holds(T, s, cards) then
            return "Not your cards"
        end
        if #T.hands[s] - #cards < 1 then
            return "Keep a card to discard"
        end
        local o, st, pts = validate(cards)
        if o == nil then
            return "That is neither a set nor a run"
        end
        drop(T, s, cards)
        local m = { st }
        for _, c in o do
            table.insert(m, c)
        end
        table.insert(T.melds, m)
        T.owners = T.owners or {}
        T.owners[#T.melds] = s
        if not T.opened[s] then
            T.freshn += 1
            T.freshpts += pts
            if T.freshpts >= OPEN_AT then
                T.opened[s], T.freshn = true, 0
            end
        end
        return nil
    end

    local function attach(T: Table, s: number, i: number, cards: { number }): string?
        if T.phase ~= "meld" or T.turn ~= s then
            return "Draw first"
        end
        if not T.opened[s] then
            return `Open first: melds worth {OPEN_AT}`
        end
        local m = T.melds[i]
        if m == nil or not holds(T, s, cards) then
            return "Not your cards"
        end
        local m2, back = attached(m, cards)
        if m2 == nil then
            return "Those cards do not go on that meld"
        end
        if #T.hands[s] - #cards + (if back > 0 then 1 else 0) < 1 then
            return "Keep a card to discard"
        end
        drop(T, s, cards)
        T.melds[i] = m2
        if back > 0 then
            table.insert(T.hands[s], back)
        end
        return nil
    end

    -- Back to before: the melds of an opening short of 40 to the hand, and a
    -- discard taken and not used to the discards.
    local function undo(T: Table, s: number)
        if T.phase ~= "meld" or T.turn ~= s then
            return
        end
        if not T.opened[s] then
            for _ = 1, T.freshn do
                if T.owners then
                    T.owners[#T.melds] = nil
                end
                local m = table.remove(T.melds)
                if m then
                    for k = 2, #m do
                        table.insert(T.hands[s], m[k])
                    end
                end
            end
            T.freshn, T.freshpts = 0, 0
        end
        local i = if T.took > 0 then table.find(T.hands[s], T.took) else nil
        if i then
            table.remove(T.hands[s], i)
            table.insert(T.pile, T.took)
            T.took, T.phase = 0, "draw"
        end
    end

    local function refuse_discard(T: Table, s: number): string?
        if T.took > 0 and table.find(T.hands[s], T.took) then
            return "Use the card you took from the discards"
        end
        if not T.opened[s] and T.freshn > 0 then
            return `Your melds make {T.freshpts}: {OPEN_AT} to open`
        end
        return nil
    end

    -- A set of all four suits, no joker in it, takes nothing more: at the end
    -- of the turn it goes to the discards (under the card discarded), and
    -- comes round again when the stock is made of them. Not when it is laid:
    -- an opening may still be taken back.
    local function clear_full_sets(T: Table)
        local melds, owners = {}, {}
        for i, m in T.melds do
            local full = m[1] == 0 and #m == 5
            for k = 2, #m do
                full = full and not joker(m[k])
            end
            if full then
                for k = 2, #m do
                    table.insert(T.pile, m[k])
                end
            else
                table.insert(melds, m)
                owners[#melds] = if T.owners then T.owners[i] else nil
            end
        end
        T.melds, T.owners = melds, owners
    end

    local function discard(T: Table, s: number, c: number): string?
        if T.phase ~= "meld" or T.turn ~= s then
            return "Draw first"
        end
        if not table.find(T.hands[s], c) then
            return "Not your card"
        end
        local why = refuse_discard(T, s)
        if why then
            return why
        end
        drop(T, s, { c })
        clear_full_sets(T)
        table.insert(T.pile, c)
        T.took, T.freshn, T.freshpts = 0, 0, 0
        if #T.hands[s] == 0 then
            T.closer = s
            end_hand(T)
        else
            T.phase = "draw"
            to_turn(T, nxt(T, s))
        end
        return nil
    end

    -- ------------------------------------------------------ the table plays

    local function cheapest(cards: { number }, cost: (number) -> number): number
        local best, bc = cards[1], math.huge
        for _, c in cards do
            local k = cost(c)
            if k < bc then
                best, bc = c, k
            end
        end
        return best
    end

    local function bot(T: Table, s: number)
        local hand = T.hands[s]
        if T.phase == "draw" then
            local top = T.pile[#T.pile]
            local take = false
            if top then
                local with = table.clone(hand)
                table.insert(with, top)
                local ms, total = find_melds(with)
                local used, laid = false, 0
                for _, m in ms do
                    laid += #m - 1
                    used = used or table.find(m, top, 2) ~= nil
                end
                take = used and laid < #with and (T.opened[s] or total >= OPEN_AT)
                if not take and T.opened[s] then
                    for _, m in T.melds do
                        if attached(m, { top }) then
                            take = true
                            break
                        end
                    end
                end
            end
            draw(T, s, if take then "P" else "S")
            return
        end
        local ms, total = find_melds(hand)
        if T.opened[s] or total >= OPEN_AT then
            for _, m in ms do
                if #hand - (#m - 1) >= 1 then
                    meld(T, s, { table.unpack(m, 2) })
                end
            end
        end
        if T.opened[s] then
            local again = true
            while again and #hand > 1 do
                again = false
                for _, c in table.clone(hand) do
                    for i, m in T.melds do
                        if #hand > 1 and attached(m, { c }) and attach(T, s, i, { c }) == nil then
                            again = true
                            break
                        end
                    end
                    if again then
                        break
                    end
                end
            end
        end
        if refuse_discard(T, s) then   -- it could not go down after all: as it was, and the stock
            undo(T, s)
            if (T.phase :: string) == "draw" then   -- undo puts it back
                draw(T, s, "S")
            end
            if refuse_discard(T, s) then
                undo(T, s)
            end
        end
        local function keep(c: number): number
            if joker(c) then
                return 1000
            end
            local k = 0
            for _, d in hand do
                if d ~= c and not joker(d) then
                    if rank(d) == rank(c) and suit(d) ~= suit(c) then
                        k += 8
                    elseif suit(d) == suit(c) and rank(d) ~= rank(c) and math.abs(rank(d) - rank(c)) <= 2 then
                        k += 6
                    end
                end
            end
            return k - points(c) + (if c == T.took then 2000 else 0)
        end
        discard(T, s, cheapest(hand, keep))
    end

    -- --------------------------------------------------------- the tables

    -- The table's own cell for any of its four, or nil.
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
            core.drop_item(ev.x, ev.y, ev.z, core.item_id("scala:table"), 1)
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
                core.net.send(p, `g {key}`)
            end
        end
    end

    -- Broken anywhere: the rest goes too, giving nothing (the one broken gave the table).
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

    -- One on the spawn's square, once a world, where there is a square.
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
        -- South of the spawn: mods/pipes' demo rebuilds x 65.., z 45..67 every start.
        local x0, y, z0 = math.floor(sx) + 4, math.floor(sy), math.floor(sz) + 8
        if not core.loaded(x0, y, z0) then
            return
        end
        laid = true
        core.storage_set("plaza", "1")
        for _, d in { { 0, 0 }, { 1, 0 }, { 0, -1 }, { 1, -1 }, { 2, 0 }, { 0, -2 }, { -1, 0 } } do
            local x, z = x0 + d[1], z0 + d[2]
            local ok = room_for(x, y, z, 1, false)
            for _, c in cells_of(x, z, 1) do
                ok = ok and core.get_block(c[1], y + 1, c[2]) == 0 and core.get_block(c[1], y - 1, c[2]) ~= 0
            end
            if ok then
                lay(x, y, z, 1)
                core.log(`scala: a table on the spawn's square at {x} {y} {z}`)
                return
            end
        end
        core.log("scala: no room by the spawn for a table")
    end)

    local function table_at(x: number, y: number, z: number): (string, Table)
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

    local function side_of(T: Table, key: string, p: number): number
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
            end
        end
        everybody(key, T)
        tell(p, `sit {key} {s}`)
    end)

    local function stand(T: Table, p: number)
        local s = seat_of(T, p)
        if s >= 0 then
            T.humans[s] = nil
            T.timer = BOT_WAIT
        end
    end

    local function reseat(key: string, T: Table, n: number)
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

    local function start(key: string, T: Table, n: number)
        reseat(key, T, n)
        T.score, T.out = per(n, 0), {}
        T.dealer = math.random(n) - 1
        deal(T)
    end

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
            else
                core.ui_button(name, r[1], 0.5, y, 11, 0.9, r[2])
                y += 1.1
            end
        end
        core.ui_show(name, true, p)
    end

    -- The rules, as the menu's "How to play" shows them (each line a text of
    -- assets/lang/it.txt and pt.txt).
    local RULES: { string } = {
        "Scala quaranta: how to play",
        "Thirteen cards each. On your turn: draw a card, lay down what you can, discard one.",
        "Draw the top of the stock, or the top discard.",
        "Set: three or four cards of a rank, all of different suits.",
        "Run: three or more of a suit in a row; the ace below the two or above the king.",
        "A joker stands for any card; a meld needs two real cards at least.",
        "To open, your first melds must be worth 40 together, in one turn:",
        "ace 11 (1 below a two), figures 10, the others their number.",
        "Until you open you may not add to the melds on the table,",
        "and the top discard is yours only if you open with it.",
        "Once open, add cards to any meld: a card a joker stands for takes its place.",
        "You close by discarding your last card. The others pay what they hold:",
        "ace 11, figures 10, joker 25, the others their number; 100 if not open.",
        "At 101 you are out: the last one in wins.",
        "If the stock runs out a third time, nobody closes and everybody pays.",
        "A set of all four suits takes nothing more: at the end of the turn it goes to the discards.",
        "Click your cards to pick them: the felt lays them down, a meld adds them,",
        "the discards take one card. Drag a card to move it in your hand.",
    }

    -- A page of rules: one line a label, Back to the menu and Close.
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

    local function show_menu(p: number, key: string, T: Table)
        menu_of[p] = key
        local s = seat_of(T, p)
        if s < 0 then
            panel(`scala:m{p}`, { { "label", "Watching the game" }, { "rules", "How to play" }, { "opts", "Options" }, { "up", "Get up" },
                                  { "close", "Close" } }, p)
            return
        end
        local rows = {}
        if T.phase == "meld" and T.turn == s and (T.freshn > 0 or (T.took > 0 and table.find(T.hands[s], T.took))) then
            table.insert(rows, { "undo", "Take back what you laid down this turn" })
        end
        if T.phase ~= "idle" then
            table.insert(rows, { "quit", "Quit the game" })
        end
        table.insert(rows, { "label", if T.phase == "idle" then "Scala quaranta: how many players?" else "A new game:" })
        table.insert(rows, { "g2", "Scala quaranta for two" })
        table.insert(rows, { "g3", "Scala quaranta for three" })
        table.insert(rows, { "g4", "Scala quaranta for four" })
        table.insert(rows, { "rules", "How to play" })
        table.insert(rows, { "opts", "Options" })
        table.insert(rows, { "up", "Get up" })
        table.insert(rows, { "close", "Close" })
        panel(`scala:m{p}`, rows, p)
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
        panel(`scala:m{p}`, rows, p)
    end

    core.event.on("core:ui_click", function(ev)
        local p = ev.player
        if ev.panel ~= `scala:m{p}` then
            return
        end
        core.ui_show(ev.panel, false, p)
        local key = menu_of[p] or ""
        local T = tables[key]
        if T == nil then
            return
        end
        local s = seat_of(T, p)
        local id = ev.id
        local g = tonumber(string.match(id, "^g(%d)$") or "")
        if id == "rules" then
            rules_panel(ev.panel, RULES, p)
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
        elseif s < 0 then
            return
        elseif id == "undo" then
            undo(T, s)
        elseif id == "quit" then
            T.phase, T.melds, T.owners, T.pile, T.stock, T.hands = "idle", {}, {}, {}, {}, per(T.n, {})
        elseif g and g >= 2 and g <= 4 then
            start(key, T, g)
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
        local s = seat_of(T, p)
        if w[1] == "menu" then
            show_menu(p, key, T)
            return
        end
        if s < 0 or not near(p, key, 8) then
            return
        end
        local why: string? = nil
        if w[1] == "new" then
            if T.phase == "hand" then
                T.dealer = nxt(T, T.dealer)
                deal(T)
            elseif T.phase == "match" then
                start(key, T, T.n)
            end
        elseif w[1] == "draw" then
            why = draw(T, s, w[3] or "S")
        elseif w[1] == "meld" then
            why = meld(T, s, uncsv(w[3]))
        elseif w[1] == "attach" then
            why = attach(T, s, tonumber(w[3]) or 0, uncsv(w[4]))
        elseif w[1] == "discard" then
            why = discard(T, s, tonumber(w[3]) or 0)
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
            local text = joined(ev.player :: number, ev.text :: string)
            if text then
                from_client(ev.player :: number, text)
            end
        end)
    end

    local idle = 0.0
    core.event.on("core:tick", function(ev)
        for key, T in tables do
            if next(T.humans) == nil then
                continue
            end
            T.timer -= ev.dt
            if T.timer <= 0 and (T.phase == "draw" or T.phase == "meld") and T.humans[T.turn] == nil then
                bot(T, T.turn)
                T.timer = BOT_WAIT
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
        x: number, y: number, z: number, mx: number, mz: number, facing: number,
        n: number, phase: string, turn: number, dealer: number, me: number,
        hand: { number }, counts: { number }, melds: { { number } }, stock: number, top: number, piles: number,
        opened: number, freshn: number, freshpts: number, took: number, score: { number }, out: number,
        names: { string }, sum: { number }, closer: number, owners: { number },
        fly: { [number]: Flight },
    }
    type Flight = { from: { number }, t0: number, flip: boolean? }
    -- Something on the felt a click can find: its middle, turn and size, and what it is.
    type Hit = { x: number, z: number, a: number, w: number, h: number, what: string }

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
    local pressed: number? = nil   -- the card of this hand the left button went down on
    local last_at: { [number]: { number } } = {}
    local hits: { Hit } = {}

    local function ask(text: string)
        if serving then
            local me = core.players()[1]
            if me then
                from_client(me, text)
            end
        else
            send(0, text)
        end
    end

    local function view_seat(_s: Seen): number
        return if seat >= 0 then seat else 0
    end

    local function yaw_of(s: Seen, q: number): number
        return seat_yaw(s.facing, s.n, q)
    end

    -- (u, v) of the frame turned `a` -- u to the right, v towards the seat -- to the world.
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
        local ax, az = -math.sin(math.rad(yaw)) * 0.2, math.cos(math.rad(yaw)) * 0.2
        return { s.mx + ax, s.y + TOP, s.mz + az }, 2.1, yaw, 64, 0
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

    local function stock_pose(s: Seen, discards: boolean): { number }
        local a = s.facing * math.pi / 2
        local x, y, z = world_at(s, a, if discards then STOCK_U else -STOCK_U, 0)
        return { x, y + 0.004, z, a, 0, 0 }
    end

    -- Where a card seat q puts down leaves from.
    local function source(s: Seen, q: number, c: number): { number }
        if q == seat and last_at[c] then
            return last_at[c]
        end
        local a = yaw_of(s, q)
        local fx, fz = -math.sin(a), -math.cos(a)
        return { s.mx - fx * (SEAT_R - GRIP_FWD), s.y + GRIP_UP, s.mz - fz * (SEAT_R - GRIP_FWD), a, 0, 0 }
    end

    local function contents(s: Seen): { [number]: boolean }
        local on = {}
        for _, m in s.melds do
            for i = 2, #m do
                on[m[i]] = true
            end
        end
        return on
    end

    -- What moved since `was`: cards laid down or discarded fly from whoever's
    -- turn it was, cards come to this hand fly from the stock or the discards.
    local function launch(was: Seen, s: Seen)
        local before = contents(was)
        for c in contents(s) do
            if not before[c] then
                s.fly[c] = { from = source(s, was.turn, c), t0 = clock }
            end
        end
        if s.top > 0 and (s.top ~= was.top or s.piles > was.piles) and s.piles >= was.piles then
            s.fly[s.top] = { from = source(s, was.turn, s.top), t0 = clock }
        end
        local had = {}
        for _, c in was.hand do
            had[c] = true
        end
        local k = 0
        for _, c in s.hand do
            if not had[c] and #was.hand > 0 then
                local from = if c == was.top then stock_pose(s, true) else stock_pose(s, false)
                s.fly[c] = { from = from, t0 = clock + k * 0.05, flip = c ~= was.top }
                k += 1
            end
        end
        for c, f in s.fly do
            if clock - f.t0 > fly_time() then
                s.fly[c] = nil
            end
        end
    end

    local function bit(mask: number, q: number): boolean
        return bit32.btest(mask, bit32.lshift(1, q))
    end

    local function sort_hand(h: { number })
        table.sort(h, function(a, b)
            if joker(a) ~= joker(b) then
                return joker(b)
            end
            if suit(a) ~= suit(b) then
                return suit(a) < suit(b)
            end
            return rank(a) < rank(b) or (rank(a) == rank(b) and a < b)
        end)
    end

    -- The hand in the order its player left it (cards are dragged about in
    -- it): what is still there where it was, what came since on the right.
    -- A fresh deal, or more coming back than stayed (an opening taken
    -- back), is sorted again.
    local function arranged(was: Seen?, phase: string, hand: { number }): { number }
        local here = {}
        for _, c in hand do
            here[c] = true
        end
        local out, had = {}, {}
        if was and was.phase ~= "hand" and was.phase ~= "match" and was.phase ~= "idle" and phase ~= "idle" then
            for _, c in was.hand do
                if here[c] then
                    table.insert(out, c)
                    had[c] = true
                end
            end
        end
        if #out * 2 < #hand then
            sort_hand(hand)
            return hand
        end
        local new = {}
        for _, c in hand do
            if not had[c] then
                table.insert(new, c)
            end
        end
        sort_hand(new)
        for _, c in new do
            table.insert(out, c)
        end
        return out
    end

    heard = function(text: string)
        local w = string.split(text, " ")
        if w[1] == "s" and #w >= 23 then
            -- s key facing n phase turn dealer me hand counts melds stock top piles opened freshn freshpts took
            -- score out names sum closer
            local x, y, z = cell_of(w[2])
            local facing = tonumber(w[3]) or 0
            local mx, mz = middle_of(x, z, facing)
            local melds = {}
            if w[11] ~= "-" then
                for _, m in string.split(w[11], ",") do
                    table.insert(melds, uncsv(m, "."))
                end
            end
            local names = string.split(w[21], "|")
            for i, n in names do
                names[i] = if n == "-" then "" else (string.gsub(n, "_", " "))
            end
            local was = seen[w[2]]
            local hand = arranged(was, w[5], uncsv(w[9]))
            local s: Seen = {
                x = x, y = y, z = z, mx = mx, mz = mz, facing = facing, n = tonumber(w[4]) or 4, phase = w[5],
                turn = tonumber(w[6]) or 0, dealer = tonumber(w[7]) or 0, me = tonumber(w[8]) or -1,
                hand = hand, counts = uncsv(w[10]), melds = melds, stock = tonumber(w[12]) or 0,
                top = tonumber(w[13]) or 0, piles = tonumber(w[14]) or 0, opened = tonumber(w[15]) or 0,
                freshn = tonumber(w[16]) or 0, freshpts = tonumber(w[17]) or 0, took = tonumber(w[18]) or 0,
                score = uncsv(w[19]), out = tonumber(w[20]) or 0, names = names, sum = uncsv(w[22]),
                closer = tonumber(w[23]) or -1, owners = uncsv(w[24]), fly = if was then was.fly else {},
            }
            if was then
                launch(was, s)
            end
            seen[w[2]] = s
            if sitting == w[2] then
                local still = {}
                for _, c in s.hand do
                    still[c] = true
                end
                for c in picked do
                    if not still[c] then
                        picked[c] = nil
                    end
                end
                if was and was.n ~= s.n then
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
            local text = joined(0, ev.text :: string)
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
        return if c > 0 then `scala:c{face(c)}` else "scala:back"
    end

    local function flying(name: string, f: Flight, to: { number }): boolean
        local t = if fly_time() > 0 then (clock - f.t0) / fly_time() else 1
        if t >= 1 then
            return false
        end
        if t < 0 then
            return true
        end
        local e, o = t * t * (3 - 2 * t), f.from
        local function ang(i: number): number
            return o[i] + ((to[i] - o[i] + math.pi) % (2 * math.pi) - math.pi) * e
        end
        core.render.model(model(if f.flip and e < 0.5 then "scala:back" else name), o[1] + (to[1] - o[1]) * e,
                          o[2] + (to[2] - o[2]) * e + math.sin(math.pi * t) * 0.1, o[3] + (to[3] - o[3]) * e,
                          ang(4), 1, ang(5), ang(6))
        return true
    end

    -- The hit under the cursor last frame: it comes up to be read.
    local lifted: Hit? = nil

    -- A card lying in the frame turned a, at (u, v); what a click on it means.
    local function lie(s: Seen, c: number, a: number, u: number, v: number, layer: number, what: string?)
        local x, y, z = world_at(s, a, u, v)
        y += 0.0004 + layer * 0.002
        local name = card_name(c)
        local f = if c > 0 then s.fly[c] else nil
        if f and flying(name, f, { x, y, z, a, 0, 0 }) then
            return
        end
        if what then
            table.insert(hits, { x = x, z = z, a = a, w = CW, h = CH, what = what .. ":" .. c })
            local l = lifted
            if l and l.what == what .. ":" .. c and c > 0 then   -- tilted up toward whoever is looking
                core.render.model(model(name), x, y + 0.08, z, yaw_of(s, view_seat(s)), 1.8, math.rad(40), 0)
                return
            end
        end
        core.render.model(model(name), x, y, z, a)
    end

    -- Where meld i lies in the viewer's frame: three columns of rows above and
    -- below the stock, and two beside it.
    local SLOTS = {
        { -0.42, -0.19 }, { 0, -0.19 }, { 0.42, -0.19 }, { -0.42, 0.19 }, { 0, 0.19 }, { 0.42, 0.19 },
        { -0.44, 0 }, { 0.44, 0 }, { -0.42, -0.38 }, { 0, -0.38 }, { 0.42, -0.38 }, { -0.42, 0.38 }, { 0, 0.38 },
        { 0.42, 0.38 }, { -0.42, -0.57 }, { 0, -0.57 }, { 0.42, -0.57 }, { -0.42, 0.57 }, { 0, 0.57 }, { 0.42, 0.57 },
    }
    local function slot(i: number): (number, number)
        local sl = SLOTS[(i - 1) % #SLOTS + 1]
        local again = (i - 1) // #SLOTS
        return sl[1] + again * 0.05, sl[2] + again * 0.04
    end

    -- Where meld i lies: on the side of whoever laid it down, in that seat's
    -- frame, the first of theirs nearest them; a meld of nobody's (an older
    -- save) in the shared slots, in the viewer's frame.
    local OWN2 = { { 0, 0.4 }, { -0.42, 0.4 }, { 0.42, 0.4 }, { 0, 0.58 }, { -0.42, 0.58 }, { 0.42, 0.58 },
                   { 0, 0.22 }, { -0.42, 0.22 }, { 0.42, 0.22 } }
    local OWN = { { -0.2, 0.4 }, { 0.2, 0.4 }, { -0.2, 0.58 }, { 0.2, 0.58 }, { 0, 0.22 } }
    local function meld_place(s: Seen, i: number, va: number): (number, number, number)
        local o = s.owners[i]
        if o == nil or o < 0 or o >= s.n then
            local u, v = slot(i)
            return va, u, v
        end
        local k = 0
        for j = 1, i do
            k += if s.owners[j] == o then 1 else 0
        end
        local list = if s.n == 2 then OWN2 else OWN
        local sl = list[(k - 1) % #list + 1]
        local again = (k - 1) // #list
        return yaw_of(s, o), sl[1] + again * 0.05, sl[2] - again * 0.04
    end


    -- A hand held up and fanned about its grip g (tools: mods/cards).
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
        local name = card_name(c)
        local to = { m[1], m[2], m[3], math.atan2(-h[1], -h[3]), math.asin(math.clamp(h[2], -1, 1)), math.atan2(cr[2], n[2]) }
        local f = if c > 0 then s.fly[c] else nil
        if f and flying(name, f, to) then
            return
        end
        core.render.model(model(name), to[1], to[2], to[3], to[4], 1, to[5], to[6])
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

    local hover_i: number? = nil   -- the card of this hand under the cursor, by index
    local dragged = false          -- the card pressed in the hand has been moved since

    local function fan_lift(i: number, c: number): number
        if dragged and c == pressed then
            return 0.06
        end
        return (if picked[c] then 0.035 else 0) + (if i == hover_i then hover_rise() else 0)
    end

    -- The card of this hand under the cursor, its index.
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
            for j = k, 1, -1 do   -- the one in front first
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

    -- What on the felt is under the cursor: a hit's `what`, "felt", or nil.
    local function felt_under(s: Seen): (string?, Hit?)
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
            if clock - f.t0 < fly_time() + 0.1 and fly_time() > 0 then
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

    local function my_turn(s: Seen): boolean
        return seat >= 0 and s.turn == seat and (s.phase == "draw" or s.phase == "meld")
    end

    core.event.on("core:input", function(ev)
        if sitting == nil then
            return
        end
        local s = seen[sitting]
        if s == nil then
            return
        end
        local a = ev.action
        if a == "key_scala:lean" then
            local mx, my = core.hud.mouse()
            if mx and my then
                leaning = { x = mx, y = my }
            end
        elseif a == "key_scala:lean_up" then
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
            local c = pressed
            local was_dragged = dragged
            pressed, dragged = nil, false
            if c == nil or seat < 0 or was_dragged then   -- dragged: already where it was let go
                return
            end
            local from, to = table.find(s.hand, c), hand_under(s)
            if from == nil or to == nil then
                return
            end
            if to == from then
                picked[c] = if picked[c] then nil else true
            else
                table.remove(s.hand, from)
                table.insert(s.hand, to, c)
            end
        elseif a == "mouse_left" then
            ev.cancel = true
            if seat < 0 or moving(s) then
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
            if not my_turn(s) then
                return
            end
            local what = felt_under(s)
            if what == nil then
                return
            end
            local n = string.match(what, "^meld(%d+):")
            local kind = if n then "meld" else string.match(what, "^(%a+)")
            local list = picked_list(s)
            if s.phase == "draw" then
                if kind == "stock" then
                    ask(`draw {sitting} S`)
                elseif kind == "pile" then
                    ask(`draw {sitting} P`)
                end
            elseif kind == "pile" or kind == "stock" then
                if #list == 1 then
                    ask(`discard {sitting} {list[1]}`)
                else
                    core.notice(core.players()[1] or 0, "Pick one card to discard")
                end
            elseif kind == "meld" and #list > 0 then
                ask(`attach {sitting} {n} {csv(list)}`)
            elseif kind == "felt" and #list >= 3 then
                ask(`meld {sitting} {csv(list)}`)
            end
        end
    end)

    -- The middle button leans over the table (movable in Options > Controls).
    core.register_key("scala:lean", "MOUSE3", "Lean over the card table")

    core.render.pass("scala:table", 100, function()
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
            if s.phase == "idle" or math.abs(s.mx - px) > 32 or math.abs(s.mz - pz) > 32 or math.abs(s.y - py) > 32 then
                continue
            end
            local here = key == sitting and seat >= 0
            local va = yaw_of(s, view_seat(s))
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
            -- the hands
            for q = 0, s.n - 1 do
                local k = s.counts[q + 1] or 0
                if here and q == seat and eye_view(s) then
                    local g, r, w, n = own_fan(s)
                    for i, c in s.hand do
                        local h, cr, m = fanned(#s.hand, i, g, r, w, n, fan_lift(i, c))
                        held(s, c, h, cr, n, m)
                    end
                elseif here and q == seat then
                    for i, c in s.hand do
                        local u = hand_u(#s.hand, i, 0.9)
                        local v = HAND_V - (if picked[c] then 0.05 else 0) - (if i == hover_i then hover_rise() else 0)
                            - (if dragged and c == pressed then 0.06 else 0)
                        lie(s, c, yaw_of(s, q), u, v, i)
                        local x, y, z = world_at(s, yaw_of(s, q), u, v)
                        last_at[c] = { x, y + 0.01, z, yaw_of(s, q), 0, 0 }
                    end
                elseif (s.names[q + 1] or "") ~= "" then
                    their_fan(s, q, k)
                else
                    for i = 1, k do
                        lie(s, 0, yaw_of(s, q), hand_u(k, i, 0.9), 0.8, i)
                    end
                end
            end
            -- the stock and the discards, in the table's own places
            local dp = stock_pose(s, true)
            local ta = s.facing * math.pi / 2
            if s.stock > 0 then
                for l = 0, math.ceil(s.stock / 12) - 1 do
                    lie(s, 0, ta, -STOCK_U, 0, l * 2, if l == math.ceil(s.stock / 12) - 1 then "stock" else nil)
                end
            end
            if s.top > 0 then
                if s.piles > 1 then
                    lie(s, 0, ta, STOCK_U, 0, 0)
                end
                lie(s, s.top, ta, STOCK_U, 0, 2, "pile")
            else
                table.insert(hits, { x = dp[1], z = dp[3], a = ta, w = CW, h = CH, what = "pile" })
            end
            -- the melds, read from here; the ones of an opening not made yet framed
            for i, m in s.melds do
                local ma, u0, v0 = meld_place(s, i, va)
                local k = #m - 1
                local step = math.min(0.032, 0.28 / math.max(k - 1, 1))
                for j = 2, #m do
                    local u = u0 + (j - 2 - (k - 1) / 2) * step
                    lie(s, m[j], ma, u, v0, j, `meld{i}`)
                end
                if i > #s.melds - s.freshn then
                    local x, y, z = world_at(s, ma, u0, v0)
                    local wide = CW + (k - 1) * step + 0.02
                    local across = (ma % math.pi) > math.pi / 4 and (ma % math.pi) < 3 * math.pi / 4
                    core.render.box(x, y + 0.0003, z, if across then CH + 0.02 else wide, 0.0006,
                                    if across then wide else CH + 0.02, 240, 200, 60, 255)
                end
            end
            if here then
                local what, hit = felt_under(s)
                lifted = if what and what ~= "felt" and not moving(s) and hover_i == nil and zoom == nil and opt_on("felt") then hit else nil
            end
        end
    end)

    -- ----------------------------------------------------------- the screen

    local function who(s: Seen, q: number): string
        if q == seat then
            return "You"
        end
        local n = s.names[q + 1] or ""
        return if n == "" then `Seat {q + 1}` else n
    end

    core.hud.pass("scala:status", 100, function()
        local s = if sitting then seen[sitting] else nil
        if s == nil then
            return
        end
        if s.phase == "idle" then
            if core.hud.zoom then core.hud.zoom(0.5, 1, core.hud.scale()) end
            core.hud.rect(0.5, 0.875, 1.0, 0.065, 0, 0, 0, 150)
            core.hud.text(0.5, 0.875, if seat >= 0 then "Right click: choose how many play" else "The table is free", 0.038)
            core.hud.text(0.5, 0.94, "Scala quaranta   --   right click: menu, get up", 0.028, 1, 230, 230, 230, 255)
            return
        end
        local vs = view_seat(s)
        local asp = math.max(core.hud.aspect(), 0.1)
        for q = 0, s.n - 1 do
            local turn = (q - vs) * 2 * math.pi / s.n
            local x, y = 0.5 + math.sin(turn) * 0.62 / asp, 0.5 + math.cos(turn) * 0.29
            if eye_view(s) and q == vs then
                x, y = 0.16, 0.9
            end
            local on = my_turn(s) and q == s.turn or ((s.phase == "draw" or s.phase == "meld") and s.turn == q)
            local label = who(s, q) .. (if q == s.dealer then "  (dealer)" else "")
                .. (if bit(s.out, q) then "  out" elseif bit(s.opened, q) then "  open" else "")
            if core.hud.zoom then core.hud.zoom(x, y, core.hud.scale()) end
            core.hud.rect(x, y, 0.36, 0.045, 0, 0, 0, if on then 190 else 110)
            core.hud.text(x, y, label, 0.03, 1, 255, if on then 220 else 255, if on then 90 else 255, 255)
        end
        -- the scores, top right
        local parts = {}
        for q = 0, s.n - 1 do
            table.insert(parts, `{who(s, q)} {s.score[q + 1] or 0}`)
        end
        local sx = 1 - 0.53 / asp
        if core.hud.zoom then core.hud.zoom(1, 0, core.hud.scale()) end
        core.hud.rect(sx, 0.1, 1.0, 0.1, 0, 0, 0, 140)
        core.hud.text(sx, 0.075, "Scala quaranta: out at 101", 0.03)
        core.hud.text(sx, 0.115, table.concat(parts, "   "), 0.024, 1, 230, 230, 230, 255)
        -- the line under the table
        local line, hint
        local list = picked_list(s)
        if s.phase == "hand" or s.phase == "match" then
            local lines = { if s.closer >= 0 then `Closed by {who(s, s.closer)}` else "Nobody closed: the stock ran out three times" }
            for q = 0, s.n - 1 do
                if q ~= s.closer and (s.sum[q + 1] or 0) > 0 then
                    table.insert(lines, `{who(s, q)}: +{s.sum[q + 1]} (now {s.score[q + 1] or 0})`
                        .. (if bit(s.out, q) then ", out" else ""))
                end
            end
            if s.phase == "match" then
                local w = -1
                for q = 0, s.n - 1 do
                    if not bit(s.out, q) then
                        w = q
                    end
                end
                table.insert(lines, if w >= 0 then `Match over, winner: {who(s, w)}` else "Match over")
            end
            for i, l in lines do
                if core.hud.zoom then core.hud.zoom(0.5, 0.4, core.hud.scale()) end
                local y = 0.4 + (i - 1) * 0.055
                core.hud.rect(0.5, y, 1.2, 0.05, 0, 0, 0, 170)
                core.hud.text(0.5, y, l, 0.032)
            end
            line = if s.phase == "match" then "Click: another match" else "Click: the next hand"
            hint = "right click: another game, get up"
        elseif my_turn(s) and s.phase == "draw" then
            line = "Your turn: draw from the stock, or take the top discard"
            hint = "right click: menu   --   drag a card to move it"
        elseif my_turn(s) then
            if #list == 0 then
                line = if bit(s.opened, seat) then "Pick cards to lay down or add, or one to discard"
                    elseif s.freshn > 0 then `Opening: {s.freshpts} of {OPEN_AT} -- lay down more, or take them back (menu)`
                    else `Pick cards to lay down ({OPEN_AT} to open), or one to discard`
            elseif #list == 1 then
                line = "One card: click the discards to discard it, or a meld to add it"
            else
                local o, _, pts = validate(list)
                line = if o then `{#list} cards, worth {pts}: click the felt to lay them down` .. (if bit(s.opened, seat) then ", or a meld to add them" else "")
                    else `{#list} cards: not a meld yet` .. (if bit(s.opened, seat) then " -- click a meld to add them" else "")
            end
            hint = "right click: menu (take back, quit, get up)"
        else
            line = if seat < 0 then `Turn: {who(s, s.turn)}` else `Turn: {who(s, s.turn)} -- pick your cards meanwhile`
            hint = if seat < 0 then "Watching -- right click: get up" else "right click: menu   --   drag a card to move it"
        end
        -- the card under the cursor, by name
        local hv = if seat >= 0 then hover_i else nil
        local named: string? = nil
        if not opt_on("name") then
            named = nil
        elseif hv and s.hand[hv] then
            named = name_of(s.hand[hv])
        else
            local l = lifted
            local c = if l then tonumber(string.match(l.what, ":(%d+)$") or "") else nil
            if c and c > 0 then
                named = name_of(c)
            end
        end
        if named then
            local nx, ny = if eye_view(s) then 0.5 else 0.77, if eye_view(s) then 0.885 else 0.805
            if core.hud.zoom then core.hud.zoom(nx, ny, core.hud.scale()) end
            core.hud.rect(nx, ny, 0.4, 0.05, 0, 0, 0, 170)
            core.hud.text(nx, ny, named, 0.034, 1, 255, 235, 150, 255)
        end
        local ly = if eye_view(s) then 0.3 else 0.875
        if core.hud.zoom then core.hud.zoom(0.5, ly, core.hud.scale()) end
        core.hud.rect(0.5, ly, 1.3, 0.065, 0, 0, 0, 150)
        core.hud.text(0.5, ly, line, 0.032)
        if eye_view(s) then
            if core.hud.zoom then core.hud.zoom(0.74, 0.95, core.hud.scale()) end
            core.hud.text(0.74, 0.95, `{hint}   --   V: from above   --   wheel: zoom, middle button: lean`, 0.022, 1, 230, 230, 230, 255)
        else
            if core.hud.zoom then core.hud.zoom(0.5, 0.94, core.hud.scale()) end
            core.hud.text(0.5, 0.94, if seat >= 0 then `{hint}   --   V: in hand   --   wheel: zoom, middle button: lean` else hint, 0.028, 1, 230, 230, 230, 255)
        end
    end)
end
