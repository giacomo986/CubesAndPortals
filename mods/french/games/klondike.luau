--!strict
-- Klondike, the patience, for one: seven columns of one to seven cards, the
-- top one face up, the rest the stock. Build the four foundations up by suit
-- from the ace to the king; in the columns, down in alternating colours, a
-- king (or a run from a king) alone into an empty column. The stock turns one
-- card at a time, or three, as many times as you like.

local L = require("../lib")

local G: any = {
    id = "klondike",
    title = "Klondike",
    choices = { { 1, "Klondike, one card at a time", "1" }, { 1, "Klondike, three cards at a time", "3" } },
    rules = {
        "Klondike: how to play",
        "A patience for one. Seven columns, the top card of each face up; the rest is the stock.",
        "Build the four foundations up by suit, from the ace to the king.",
        "In the columns build down in alternating colours: a red six on a black seven.",
        "Move a face-up card with all the cards on it; a hidden card turns when uncovered.",
        "Only a king, or a run from a king, goes into an empty column.",
        "Click the stock to turn one card (or three); empty, it takes the turned cards back.",
        "Drag a card where it goes, or click it and then the place. To the foundations: every card that can go.",
        "All 52 on the foundations and you have won.",
    },
    server = {},
    client = {},
}

-- ------------------------------------------------------------------ server

local S = G.server

function S.start(T: any)
    local was = T.g or {}
    T.g = { won = was.won or 0, played = was.played or 0 }   -- another deal keeps the count
    S.deal(T)
end

function S.deal(T: any)
    local g = T.g
    local d = L.deck(1, 0)
    L.shuffle(d)
    g.cols, g.up = {}, {}
    for i = 1, 7 do
        g.cols[i] = {}
        for _ = 1, i do
            table.insert(g.cols[i], table.remove(d) :: number)
        end
        g.up[i] = i
    end
    g.stock, g.waste, g.found = d, {}, { [0] = 0, 0, 0, 0 }
    g.three = T.variant == "3"
    g.moves, g.idle, g.result = 0, 0, ""
    g.played += 1
    T.phase = "play"
end

local function top(list: { number }): number
    return list[#list] or 0
end

-- Card c on top of column i?
local function fits_col(g: any, i: number, c: number): boolean
    local col = g.cols[i]
    if #col == 0 then
        return L.rank(c) == 13
    end
    local t = top(col)
    return g.up[i] <= #col and L.red(t) ~= L.red(c) and L.rank(t) == L.rank(c) + 1
end

local function fits_found(g: any, c: number): boolean
    return g.found[L.suit(c)] == L.rank(c) - 1
end

local function turn_up(g: any, i: number)
    if g.up[i] > #g.cols[i] then
        g.up[i] = math.max(#g.cols[i], 1)
    end
end

local function won(T: any)
    local g = T.g
    local n = 0
    for s = 0, 3 do
        n += g.found[s]
    end
    if n == 52 then
        g.result, g.won = "won", g.won + 1
        T.phase = "match"
    end
end

local function draw(g: any): string?
    if #g.stock == 0 then
        if #g.waste == 0 then
            return "Nothing left to turn"
        end
        for i = #g.waste, 1, -1 do
            table.insert(g.stock, g.waste[i])
        end
        g.waste = {}
        return nil
    end
    for _ = 1, if g.three then 3 else 1 do
        local c = table.remove(g.stock)
        if c then
            table.insert(g.waste, c)
        end
    end
    return nil
end

-- from: "w", "f<suit>", "t<col>.<index>"; to: "f" or "t<col>".
local function move(T: any, from: string, to: string): string?
    local g = T.g
    local cards: { number } = {}
    local col, idx = string.match(from, "^t(%d)%.(%d+)$")
    local fs = string.match(from, "^f(%d)$")
    if from == "w" then
        if #g.waste == 0 then
            return "Nothing turned"
        end
        cards = { top(g.waste) }
    elseif col and idx then
        local i, k = tonumber(col :: string) :: number, tonumber(idx :: string) :: number
        local c = g.cols[i]
        if c == nil or k < g.up[i] or k > #c then
            return "That card is not free"
        end
        cards = { table.unpack(c :: { number }, k) }
    elseif fs then
        local s = tonumber(fs :: string) :: number
        if (g.found[s] or 0) == 0 then
            return "Empty"
        end
        cards = { s * 13 + g.found[s] }
    else
        return "Pick a card first"
    end
    local tc = string.match(to, "^t(%d)$")
    if to == "f" then
        if #cards ~= 1 or not fits_found(g, cards[1]) then
            return "That card does not go on a foundation yet"
        end
        if fs then
            return nil
        end
    elseif tc then
        local i = tonumber(tc :: string) :: number
        if g.cols[i] == nil or not fits_col(g, i, cards[1]) then
            return "That does not go there"
        end
        if col and tonumber(col :: string) == i then
            return nil
        end
    else
        return "Not there"
    end
    -- take them
    if from == "w" then
        table.remove(g.waste)
    elseif col and idx then
        local i = tonumber(col :: string) :: number
        for _ = 1, #cards do
            table.remove(g.cols[i])
        end
        turn_up(g, i)
    elseif fs then
        g.found[tonumber(fs :: string) :: number] -= 1
    end
    -- put them
    if to == "f" then
        g.found[L.suit(cards[1])] = L.rank(cards[1])
    else
        local i = tonumber(tc :: string) :: number
        local was = #g.cols[i]
        for _, c in cards do
            table.insert(g.cols[i], c)
        end
        if was == 0 then
            g.up[i] = 1
        end
    end
    g.moves += 1
    won(T)
    return nil
end

-- Every card that can go to a foundation goes, again and again.
local function home(T: any): boolean
    local g = T.g
    local any = false
    local again = true
    while again and T.phase == "play" do
        again = false
        if #g.waste > 0 and fits_found(g, top(g.waste)) then
            move(T, "w", "f")
            again, any = true, true
        end
        for i = 1, 7 do
            local c = g.cols[i]
            if #c > 0 and fits_found(g, top(c)) then
                move(T, `t{i}.{#c}`, "f")
                again, any = true, true
            end
        end
    end
    return any
end

function S.act(T: any, _q: number, w: { string }): string?
    local g = T.g
    if w[1] == "draw" then
        return draw(g)
    elseif w[1] == "move" then
        return move(T, w[2] or "", w[3] or "")
    elseif w[1] == "home" then
        return if home(T) then nil else "Nothing goes to the foundations now"
    elseif w[1] == "resign" then
        g.result = "lost"
        T.phase = "match"
    end
    return nil
end

function S.due(T: any): { number }
    return { 0 }
end

-- The table playing alone (nobody in the seat): home, uncover, turn; it gives
-- up after three turns of the stock with nothing done.
function S.bot(T: any, _q: number)
    local g = T.g
    if home(T) then
        g.idle = 0
        return
    end
    -- a run that uncovers a card, or a king to an empty column from a pile with cards under it
    for i = 1, 7 do
        local k = g.up[i]
        if k <= #g.cols[i] then
            local c = g.cols[i][k]
            for j = 1, 7 do
                if j ~= i and fits_col(g, j, c) and (k > 1 or #g.cols[j] > 0) then
                    move(T, `t{i}.{k}`, `t{j}`)
                    g.idle = 0
                    return
                end
            end
        end
    end
    if #g.waste > 0 then
        local c = top(g.waste)
        for j = 1, 7 do
            if fits_col(g, j, c) then
                move(T, "w", `t{j}`)
                g.idle = 0
                return
            end
        end
    end
    g.idle += 1
    if g.idle > 3 * (#g.stock + #g.waste + 2) then
        g.result = "lost"
        T.phase = "match"
        return
    end
    draw(g)
end

function S.check(T: any): string?
    local g = T.g
    local n = #g.stock + #g.waste
    for i = 1, 7 do
        n += #g.cols[i]
    end
    for s = 0, 3 do
        n += g.found[s]
    end
    return if n == 52 then nil else `{n} cards`
end

function S.view(T: any, _me: number): any
    local g = T.g
    local cols = {}
    for i = 1, 7 do
        local c = {}
        for k, x in g.cols[i] do
            c[k] = if k >= g.up[i] then x else 0
        end
        cols[i] = c
    end
    local waste = {}
    for k = math.max(1, #g.waste - 2), #g.waste do
        table.insert(waste, g.waste[k])
    end
    return { cols = cols, stock = #g.stock, waste = waste, found = g.found, moves = g.moves, result = g.result,
             won = g.won, played = g.played, three = g.three, turn = -1 }
end

-- ------------------------------------------------------------------ client

local K = G.client
K.from_above = true
K.above = { 1.1, 0.24, 72 }   -- nearer than the table's view from above, over the layout
local chosen: string? = nil   -- the card picked to move, as move's `from`
local grabbed = false          -- picked by the press still held: dragged if the cursor moves
local grab_at: { number }? = nil
local drag_moved = false

function K.hand(_v: any): { number }?
    return nil
end

function K.counts(_v: any): { number }?
    return nil
end

local COL_U = { -0.6, -0.4, -0.2, 0, 0.2, 0.4, 0.6 }
local ROW_V = 0.1

function K.draw(D: any, v: any)
    local a = D.view_yaw
    -- the stock and the turned cards
    if (v.stock or 0) > 0 then
        for l = 0, math.min(math.ceil(v.stock / 8), 4) - 1 do
            D.lie(0, a, -0.6, ROW_V, l, "stock")
        end
    else
        D.place(a, -0.6, ROW_V, "stock")
    end
    local w = v.waste or {}
    for i, c in w do
        local last = i == #w
        if not (last and chosen == "w" and drag_moved and D.held) then
            D.lie(c, a, -0.43 + (i - 1) * 0.035, ROW_V, i, if last then "w" else nil,
                  last and chosen == "w")
        end
    end
    -- the foundations
    for s = 0, 3 do
        local u = 0.18 + s * 0.14
        local r = (v.found or {})[s] or 0
        if r > 0 then
            if r > 1 then
                D.lie(s * 13 + r - 1, a, u, ROW_V, 0)
            end
            if not (chosen == `f{s}` and drag_moved and D.held) then
                D.lie(s * 13 + r, a, u, ROW_V, 2, `f{s}`, chosen == `f{s}`)
            end
        else
            D.place(a, u, ROW_V, `f{s}`)
        end
    end
    -- a pick being dragged: its cards under the cursor, not in their place
    local cu, cv = nil, nil
    if chosen and grabbed and D.held then
        cu, cv = D.cursor(a)
        local g = grab_at
        if cu and cv then
            if g == nil then
                grab_at = { cu, cv }
            elseif math.abs(cu - g[1]) + math.abs(cv - g[2]) > 0.03 then
                drag_moved = true
            end
        end
    end
    local dragging = drag_moved and cu ~= nil and cv ~= nil
    -- the columns
    local sel_col, sel_k = 0, 0
    if chosen then
        local c, k = string.match(chosen, "^t(%d)%.(%d+)$")
        sel_col, sel_k = tonumber(c or "") or 0, tonumber(k or "") or 0
    end
    for i = 1, 7 do
        local col = (v.cols or {})[i] or {}
        local vv = 0.3
        if #col == 0 then
            D.place(a, COL_U[i], vv, `t{i}.0`)
        end
        for k, c in col do
            local sel = i == sel_col and k >= sel_k
            if sel and dragging then
                D.lie(c, a, cu :: number, (cv :: number) + (k - sel_k) * 0.04, 30 + k)
            else
                D.lie(c, a, COL_U[i], vv, k, if c > 0 then `t{i}.{k}` else nil, sel)
            end
            vv += if c > 0 then 0.04 else 0.02
        end
    end
    -- the turned card or a foundation's, dragged
    if dragging and (chosen == "w" or string.match(chosen or "", "^f%d$")) then
        local c = 0
        if chosen == "w" then
            c = w[#w] or 0
        else
            local fs = tonumber(string.sub(chosen :: string, 2)) or 0
            c = fs * 13 + ((v.found or {})[fs] or 0)
        end
        if c > 0 then
            D.lie(c, a, cu :: number, cv :: number, 40)
        end
    end
end

function K.click(_D: any, _v: any, what: string): string?
    local w = string.match(what, "^([^:]+)") or what
    if w == "stock" then
        chosen = nil
        return "draw"
    end
    local col, k = string.match(w, "^t(%d)%.(%d+)$")
    local fs = string.match(w, "^f(%d)$")
    if chosen == nil then
        if w == "w" or fs or (col and k ~= "0") then
            chosen, grabbed, grab_at, drag_moved = w, true, nil, false
        end
        return nil
    end
    local from = chosen :: string
    chosen = nil
    if from == w then
        return nil
    end
    if col then
        return `move {from} t{col}`
    elseif fs then
        return `move {from} f`
    end
    return nil
end

-- The button up: a pick dragged away is dropped where the cursor is (a move
-- there, or back where it was); a pick not dragged waits for a second click.
function K.release(D: any, v: any, what: string): string?
    local was_grabbed, moved = grabbed, drag_moved
    grabbed, grab_at, drag_moved = false, nil, false
    if not (was_grabbed and moved) or chosen == nil then
        return nil
    end
    local from = chosen :: string
    local w = string.match(what, "^([^:]+)") or what
    if w == from or w == "" or w == "felt" or w == "stock" then
        chosen = nil
        return nil
    end
    return K.click(D, v, what)
end

function K.button(_D: any, _v: any, id: string): string?
    chosen = nil
    return id
end

function K.hud(D: any, v: any): (string, string?)
    D.scores(if v.three then "Klondike, three at a time" else "Klondike, one at a time",
             { { "Won", v.won or 0 }, { "Played", v.played or 1 }, { "Moves", v.moves or 0 } })
    if D.s.phase == "match" then
        chosen = nil
        D.summary({ if v.result == "won" then "All four foundations up to the king: you have won!" else "Given up" })
        return "", nil
    end
    D.button("home", "To the foundations")
    D.button("resign", "Give up")
    if chosen and grabbed and drag_moved and D.held then
        return "Let go where it goes", nil
    elseif chosen then
        return "Now click where it goes", "click it again: put it back"
    end
    return "Drag a card where it goes, or click it and then the place", nil
end

return G
