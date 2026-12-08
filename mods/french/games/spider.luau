--!strict
-- Spider, the patience, for one: two decks' worth of cards in ten columns
-- (six cards in the first four, five in the others, the top one face up), the
-- other fifty the stock, dealt ten at a time, one on every column. Build down
-- in the columns whatever the suit; but only a run of one suit moves together,
-- and a run of one suit from the king to the ace leaves the table. All eight
-- runs gone and you have won. With one suit (all spades), two (spades and
-- hearts) or all four.

local L = require("../lib")

local G: any = {
    id = "spider",
    title = "Spider",
    choices = { { 1, "Spider, one suit", "1" }, { 1, "Spider, two suits", "2" }, { 1, "Spider, four suits", "4" } },
    rules = {
        "Spider: how to play",
        "A patience for one with 104 cards. Ten columns, the top card of each face up; the other fifty are the stock.",
        "In the columns build down whatever the suit: any six on any seven.",
        "Only a run of one suit, each card one lower than the one under it, moves together; a hidden card turns when uncovered.",
        "Any card, or any run of one suit, goes into an empty column.",
        "Click the stock to deal a card face up on every column: only with no column empty.",
        "A run of one suit from the king down to the ace leaves the table by itself.",
        "Drag a card where it goes, or click it and then the place. A double click sends it where it fits best.",
        "All eight runs off the table and you have won. One suit is the easiest; four the hardest.",
    },
    server = {},
    client = {},
}

local COLS = 10

-- ------------------------------------------------------------------ server

local S = G.server

function S.start(T: any)
    local was = T.g or {}
    T.g = { won = was.won or 0, played = was.played or 0 }   -- another deal keeps the count
    S.deal(T)
end

-- The 104 cards for 1, 2 or 4 suits: eight runs, each of one suit and a deck
-- of its own (L.card), so that no two cards are the same card. Other decks
-- every deal (`game`, round 40): a card's number is where the table saw it
-- last, and the same numbers again made a new deal's cards fly in from where
-- the last deal had left them.
local function cards_for(suits: number, game: number): { number }
    local order = if suits == 1 then { 3 } elseif suits == 2 then { 3, 0 } else { 3, 0, 2, 1 }
    local d = {}
    for run = 0, 7 do
        local su = order[run % #order + 1]
        for r = 1, 13 do
            table.insert(d, L.card(2 + (game % 40) * 8 + run, su * 13 + r))
        end
    end
    return d
end

function S.deal(T: any)
    local g = T.g
    g.suits = tonumber(T.variant) or 1
    local d = cards_for(g.suits, g.played)
    L.shuffle(d)
    g.cols, g.up = {}, {}
    for i = 1, COLS do
        g.cols[i] = {}
        for _ = 1, if i <= 4 then 6 else 5 do
            table.insert(g.cols[i], table.remove(d) :: number)
        end
        g.up[i] = #g.cols[i]
    end
    g.stock, g.done, g.runs = d, {}, {}
    g.moves, g.idle, g.result = 0, 0, ""
    g.played += 1
    T.phase = "play"
end

local function top(list: { number }): number
    return list[#list] or 0
end

local function turn_up(g: any, i: number)
    if g.up[i] > #g.cols[i] then
        g.up[i] = math.max(#g.cols[i], 1)
    end
end

-- From card k of column i to the top: face up, one suit, each one lower?
local function run_from(g: any, i: number, k: number): boolean
    local col = g.cols[i]
    if col == nil or k < g.up[i] or k > #col then
        return false
    end
    for j = k + 1, #col do
        local a, b = col[j - 1], col[j]
        if L.suit(a) ~= L.suit(b) or L.rank(a) ~= L.rank(b) + 1 then
            return false
        end
    end
    return true
end

-- Card c on column i: empty, or its top face up and one higher.
local function fits_col(g: any, i: number, c: number): boolean
    local col = g.cols[i]
    if #col == 0 then
        return true
    end
    return g.up[i] <= #col and L.rank(top(col)) == L.rank(c) + 1
end

local function won(T: any)
    local g = T.g
    if #g.done == 8 then
        g.result, g.won = "won", g.won + 1
        T.phase = "match"
    end
end

-- A run of one suit from the king to the ace on top of column i leaves it.
local function complete(T: any, i: number)
    local g = T.g
    local col = g.cols[i]
    local n = #col
    if n < 13 or L.rank(col[n]) ~= 1 then
        return
    end
    local k = n - 12
    if L.rank(col[k]) ~= 13 or not run_from(g, i, k) then
        return
    end
    table.insert(g.done, col[k])
    local run = {}
    for _ = 1, 13 do
        table.insert(run, 1, table.remove(col) :: number)
    end
    g.runs = g.runs or {}   -- (a game kept from before runs were)
    table.insert(g.runs, run)   -- the king first: drawn at the top, so they fly there
    turn_up(g, i)
    won(T)
end

local function deal_row(T: any): string?
    local g = T.g
    if #g.stock == 0 then
        return "Nothing left to deal"
    end
    for i = 1, COLS do
        if #g.cols[i] == 0 then
            return "Fill every column before you deal"
        end
    end
    for i = 1, COLS do
        local c = table.remove(g.stock)
        if c then
            table.insert(g.cols[i], c)
        end
    end
    g.moves += 1
    for i = 1, COLS do
        complete(T, i)
    end
    return nil
end

-- The best column for the run from card k of column i: one whose top is the
-- same suit and one higher, else any one higher, else an empty one.
local function best_for(g: any, i: number, k: number): number?
    local c = g.cols[i][k]
    local any, empty = nil, nil
    for j = 1, COLS do
        if j ~= i then
            local col = g.cols[j]
            if #col == 0 then
                -- not a whole column into an empty one: nothing gained
                if empty == nil and k > 1 then empty = j end
            elseif fits_col(g, j, c) then
                if L.suit(top(col)) == L.suit(c) then
                    return j
                end
                any = any or j
            end
        end
    end
    return any or empty
end

-- from: "t<col>.<index>"; to: "t<col>", or "best".
local function move(T: any, from: string, to: string): string?
    local g = T.g
    local col, idx = string.match(from, "^t(%d+)%.(%d+)$")
    if not (col and idx) then
        return "Pick a card first"
    end
    local i, k = tonumber(col :: string) :: number, tonumber(idx :: string) :: number
    if g.cols[i] == nil or k < g.up[i] or k > #g.cols[i] then
        return "That card is not free"
    end
    if not run_from(g, i, k) then
        return "Only a run of one suit moves together"
    end
    local j: number? = nil
    if to == "best" then
        j = best_for(g, i, k)
        if j == nil then
            return "That does not go anywhere"
        end
    else
        j = tonumber(string.match(to, "^t(%d+)$") or "")
    end
    if j == nil or g.cols[j] == nil then
        return "Not there"
    end
    if j == i then
        return nil
    end
    local cards = { table.unpack(g.cols[i] :: { number }, k) }
    if not fits_col(g, j, cards[1]) then
        return "That does not go there"
    end
    for _ = 1, #cards do
        table.remove(g.cols[i])
    end
    turn_up(g, i)
    local was = #g.cols[j]
    for _, c in cards do
        table.insert(g.cols[j], c)
    end
    if was == 0 then
        g.up[j] = 1
    end
    g.moves += 1
    complete(T, j)
    return nil
end

function S.act(T: any, _q: number, w: { string }): string?
    local g = T.g
    if w[1] == "deal" then
        return deal_row(T)
    elseif w[1] == "move" then
        return move(T, w[2] or "", w[3] or "")
    elseif w[1] == "resign" then
        g.result = "lost"
        T.phase = "match"
    end
    return nil
end

function S.due(_T: any): { number }
    return { 0 }
end

-- The table playing alone (nobody in the seat): a run that uncovers a hidden
-- card or joins its own suit, else a deal; with no deal left and nothing
-- done for a while, it gives up.
function S.bot(T: any, _q: number)
    local g = T.g
    for _, want in { "uncover", "suit" } do
        for i = 1, COLS do
            local col = g.cols[i]
            -- the longest run of one suit on top
            local k = #col
            while k > g.up[i] and run_from(g, i, k - 1) do
                k -= 1
            end
            if #col > 0 then
                local c = col[k]
                for j = 1, COLS do
                    local cj = g.cols[j]
                    if j ~= i and #cj > 0 and fits_col(g, j, c) then
                        local ok = if want == "uncover" then k > 1 and k == g.up[i] and g.up[i] > 1
                            else L.suit(top(cj)) == L.suit(c) and not (k > 1 and run_from(g, i, k - 1))
                        if ok then
                            move(T, `t{i}.{k}`, `t{j}`)
                            g.idle = 0
                            return
                        end
                    end
                end
            end
        end
    end
    -- an empty column: filled with a whole run of one suit (never half of
    -- one, which the next move would put back) from a column with cards
    -- under it, so the stock can be dealt
    for j = 1, COLS do
        if #g.cols[j] == 0 then
            for i = 1, COLS do
                local col = g.cols[i]
                local k = #col
                while k > g.up[i] and run_from(g, i, k - 1) do
                    k -= 1
                end
                if k > 1 then
                    move(T, `t{i}.{k}`, `t{j}`)
                    g.idle += 1
                    if g.idle > 40 then
                        g.result = "lost"
                        T.phase = "match"
                    end
                    return
                end
            end
        end
    end
    if deal_row(T) == nil then
        g.idle = 0
        return
    end
    g.result = "lost"
    T.phase = "match"
end

function S.auto(_T: any): any
    return false
end

function S.check(T: any): string?
    local g = T.g
    local n = #g.stock + #g.done * 13
    for i = 1, COLS do
        n += #g.cols[i]
    end
    return if n == 104 then nil else `{n} cards`
end

function S.view(T: any, _me: number): any
    local g = T.g
    local cols = {}
    for i = 1, COLS do
        local c = {}
        for k, x in g.cols[i] do
            c[k] = if k >= g.up[i] then x else 0
        end
        cols[i] = c
    end
    return { cols = cols, stock = #g.stock, done = g.done, runs = g.runs or {}, moves = g.moves, result = g.result,
             won = g.won, played = g.played, suits = g.suits, turn = -1 }
end

-- ------------------------------------------------------------------ client

local K = G.client
K.from_above = true
K.flat = true                 -- no card lifted to the eye under the cursor: all are in sight
K.above = { 1.25, 0.22, 72 }  -- a little further than klondike's: ten columns, and long ones
local chosen: string? = nil   -- the card picked to move, as move's `from`
local grabbed = false          -- picked by the press still held: dragged if the cursor moves
local grab_at: { number }? = nil
local drag_moved = false
local dropped: { from: string, u: number, v: number, view: any, t: number, shake: boolean }? = nil
local SHAKE = 0.45
local last_click: { what: string, t: number }? = nil
-- The view last drawn, and whether it came by a deal from the stock (K.draw).
local seen_view: any = nil
local seen_stock, seen_played = 0, 0
local dealt = false

function K.hand(_v: any): { number }?
    return nil
end

function K.counts(_v: any): { number }?
    return nil
end

local CARRY = 40   -- the layer a dragged card rides at, over any column's
local COL_U = {}
for i = 1, COLS do
    COL_U[i] = -0.5175 + (i - 1) * 0.115
end
-- Higher up the felt than klondike's: the stock and the runs off at the far
-- edge, so a long column has room before it closes up (it was squeezed at the
-- near edge).
local ROW_V = -0.12
local COL_V, COL_END = 0.1, 0.8   -- a column's first card, and how far down its last may go
local HID, UP = 0.02, 0.04

-- How far apart a column's hidden cards and its face-up ones lie: closer
-- together as it grows, so the longest still ends on the felt.
local function steps(col: { number }): (number, number)
    local hidden, shown = 0, 0
    for _, c in col do
        if c > 0 then shown += 1 else hidden += 1 end
    end
    local up = UP
    if shown > 1 then
        up = math.clamp((COL_END - COL_V - hidden * HID) / (shown - 1), 0.016, UP)
    end
    return HID, up
end

local function card_v(col: { number }, k: number): number
    local h, up = steps(col)
    local vv = COL_V
    for j = 1, k - 1 do
        vv += if (col[j] or 0) > 0 then up else h
    end
    return vv
end

local function pick_pos(v: any, w: string): (number, number)
    local col, k = string.match(w, "^t(%d+)%.(%d+)$")
    local i, kk = tonumber(col or "") or 1, tonumber(k or "") or 1
    return COL_U[i] or 0, card_v((v.cols or {})[i] or {}, kk)
end

-- From card k of a column seen to its top: one suit, each one lower?
local function seen_run(cl: { number }, k: number): boolean
    if (cl[k] or 0) <= 0 then
        return false
    end
    for j = k + 1, #cl do
        local a, b = cl[j - 1], cl[j]
        if L.suit(a) ~= L.suit(b) or L.rank(a) ~= L.rank(b) + 1 then
            return false
        end
    end
    return true
end

function K.draw(D: any, v: any)
    local a = D.view_yaw
    local dr = dropped
    if dr and (if dr.shake then D.clock - dr.t > SHAKE else (dr.view ~= v or D.clock - dr.t > 0.6)) then
        dr, dropped = nil, nil
    end
    -- the stock: a back for every deal left
    local deals = math.ceil((v.stock or 0) / COLS)
    if deals > 0 then
        for l = 0, deals - 1 do
            D.lie(0, a, COL_U[1] + l * 0.012, ROW_V, l, "stock")
        end
    else
        D.place(a, COL_U[1], ROW_V, "stock")
    end
    -- the runs taken off, on the right: all thirteen of each, the king on
    -- top, so a run made flies up from its column whole
    for j = 1, 8 do
        local u = COL_U[COLS - 8 + j]
        local run = (v.runs or {})[j]
        if run then
            for k = #run, 1, -1 do
                D.lie(run[k], a, u, ROW_V, 1 + #run - k)
            end
        elseif (v.done or {})[j] then
            D.lie((v.done :: { number })[j], a, u, ROW_V, 1)
        else
            D.box(a, u, ROW_V, 0.0008, D.cw, D.ch, 15, 30, 70)
        end
    end
    -- a pick being dragged: its cards under the cursor, not in their place
    local cu, cv = nil, nil
    if chosen and grabbed and D.held then
        cu, cv = D.cursor(a, CARRY)
        local g = grab_at
        if cu and cv then
            if g == nil then
                local pu, pv = pick_pos(v, chosen :: string)
                g = { cu, cv, pu - cu, pv - cv }
                grab_at = g
            elseif math.abs(cu - g[1]) + math.abs(cv - g[2]) > 0.03 then
                drag_moved = true
            end
            local gg = g :: { number }
            cu, cv = cu + gg[3], cv + gg[4]
        end
    end
    local dragging = drag_moved and cu ~= nil and cv ~= nil
    local moving = chosen
    if dr then
        dragging, moving, cu, cv = true, dr.from, dr.u, dr.v
        if dr.shake then
            local e = D.clock - dr.t
            cu = (cu :: number) + math.sin(e * math.pi * 2 * 7) * 0.03 * (1 - e / SHAKE)
        end
    end
    local sel_col, sel_k = 0, 0
    if moving then
        local c, k = string.match(moving, "^t(%d+)%.(%d+)$")
        sel_col, sel_k = tonumber(c or "") or 0, tonumber(k or "") or 0
    end
    -- the columns. A card seen for the first time comes off the stock when it
    -- was dealt (the tops, the stock less than it was) and turns where it lies
    -- otherwise: a hidden card uncovered, the deal's first face-up cards.
    if v ~= seen_view then
        dealt = (v.stock or 0) < seen_stock and (v.played or 0) == seen_played
        seen_view, seen_stock, seen_played = v, v.stock or 0, v.played or 0
    end
    for i = 1, COLS do
        local col = (v.cols or {})[i] or {}
        local h, up = steps(col)
        local vv = COL_V
        if #col == 0 then
            D.place(a, COL_U[i], vv, `t{i}.0`)
        end
        local dv = 0
        for k, c in col do
            local sel = i == sel_col and k >= sel_k
            if sel and dragging then
                D.carry(c, a, cu :: number, (cv :: number) + dv, CARRY + k - sel_k)
                dv += up
            else
                if dealt and k == #col then
                    D.source(a, COL_U[1], ROW_V)
                else
                    D.source(a, COL_U[i], vv)
                end
                D.lie(c, a, COL_U[i], vv, k, if c > 0 then `t{i}.{k}` else nil, sel)
            end
            vv += if c > 0 then up else h
        end
    end
    D.source()
end

function K.click(D: any, v: any, what: string): string?
    local w = string.match(what, "^([^:]+)") or what
    if w == "stock" then
        chosen = nil
        return "deal"
    end
    local col, k = string.match(w, "^t(%d+)%.(%d+)$")
    -- a double click on a run sends it where it fits best
    local lc = last_click
    last_click = { what = w, t = D.clock }
    if lc and lc.what == w and D.clock - lc.t < 0.4 and col and k ~= "0" then
        chosen, grabbed, last_click = nil, false, nil
        return `move {w} best`
    end
    if chosen == nil then
        if col and k ~= "0" then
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
    end
    return nil
end

-- A drop near a column the pick may go on counts as on it: the nearest one
-- (anywhere along it) within reach of the card's middle at (pu, pv).
local function drop_near(v: any, from: string, pu: number, pv: number): string?
    local col, k = string.match(from, "^t(%d+)%.(%d+)$")
    local src = tonumber(col or "") or 0
    local cl = (v.cols or {})[src] or {}
    local kk = tonumber(k or "") or 0
    local c = cl[kk] or 0
    if c <= 0 or not seen_run(cl, kk) then
        return nil
    end
    local best, near = nil, math.huge
    for j = 1, COLS do
        local cj = (v.cols or {})[j] or {}
        local t = cj[#cj] or 0
        local fits = #cj == 0 or (t > 0 and L.rank(t) == L.rank(c) + 1)
        if j ~= src and fits then
            local top_v = card_v(cj, math.max(#cj, 1))
            local du = math.abs(pu - COL_U[j])
            local dv = math.max(COL_V - pv, pv - (top_v + 0.04), 0)
            if du < 0.08 and dv < 0.2 and du + dv < near then
                best, near = `move {from} t{j}`, du + dv
            end
        end
    end
    return best
end

function K.release(D: any, v: any, what: string): string?
    local was_grabbed, moved, g = grabbed, drag_moved, grab_at
    grabbed, grab_at, drag_moved = false, nil, false
    if not (was_grabbed and moved) or chosen == nil then
        return nil
    end
    last_click = nil
    local from = chosen :: string
    local cu, cv = D.cursor(D.view_yaw, CARRY)
    if cu and cv and g then
        local pu, pv = cu + g[3], cv + g[4]
        local words = drop_near(v, from, pu, pv)
        if words then
            chosen = nil
            dropped = { from = from, u = pu, v = pv, view = v, t = D.clock, shake = false }
            return words
        end
        local w = string.match(what, "^([^:]+)") or what
        if w ~= from then
            dropped = { from = from, u = pu, v = pv, view = v, t = D.clock, shake = true }
        end
    end
    chosen = nil
    return nil
end

function K.button(_D: any, _v: any, id: string): string?
    chosen = nil
    return id
end

function K.hud(D: any, v: any): (string, string?)
    local title = if v.suits == 4 then "Spider, four suits" elseif v.suits == 2 then "Spider, two suits" else "Spider, one suit"
    D.scores(title, { { "Won", v.won or 0 }, { "Played", v.played or 1 }, { "Moves", v.moves or 0 },
                      { "Deals left", math.ceil((v.stock or 0) / COLS) } })
    if D.s.phase == "match" then
        chosen = nil
        D.summary({ if v.result == "won" then "All eight runs off the table: you have won!" else "Given up" })
        return "", nil
    end
    D.button("resign", "Give up")
    if chosen and grabbed and drag_moved and D.held then
        return "Let go where it goes", nil
    elseif chosen then
        return "Now click where it goes", "click it again: put it back"
    end
    return "Drag a card where it goes, or click it and then the place", nil
end

return G
