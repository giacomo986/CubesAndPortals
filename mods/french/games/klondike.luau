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
        "Drag a card where it goes, or click it and then the place. A double click sends a card up to its foundation. To the foundations: every card that can go.",
        "All 52 on the foundations and you have won. With every card face up (and the stock empty, three at a time) they go up by themselves.",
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
    -- Another deck's numbers every deal (round 40): a card's number is where
    -- the table saw it last, and the same numbers again made a new deal's
    -- cards fly in from where the last deal had left them (spider's, seen).
    g.base = L.card(2 + g.played % 40, 0)
    local d = {}
    for f = 1, 52 do
        d[f] = g.base + f
    end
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
        cards = { (g.base or 0) + s * 13 + g.found[s] }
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

-- Every card face up and none to dig out of the stock: the game is won, and
-- the cards go up by themselves, the lowest first, one at a time.
function S.auto(T: any): any
    local g = T.g
    if T.phase ~= "play" or (g.three and #g.stock + #g.waste > 0) then
        return false
    end
    for i = 1, 7 do
        if #g.cols[i] > 0 and g.up[i] > 1 then
            return false
        end
    end
    local from: string? = nil
    local low = 99
    if #g.waste > 0 and fits_found(g, top(g.waste)) then
        from = "w"
        low = L.rank(top(g.waste))
    end
    for i = 1, 7 do
        local c = g.cols[i]
        if #c > 0 and fits_found(g, top(c)) and L.rank(top(c)) < low then
            from = `t{i}.{#c}`
            low = L.rank(top(c))
        end
    end
    if from then
        g.adraw = 0
        move(T, from :: string, "f")
        return 0.2
    end
    -- the one wanted is in the stock (one at a time: turning finds it)
    g.adraw = (g.adraw or 0) + 1
    if g.adraw > #g.stock + #g.waste + 1 then
        return false
    end
    draw(g)
    return 0.12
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
    for k = math.max(1, #g.waste - 3), #g.waste do
        table.insert(waste, g.waste[k])
    end
    return { cols = cols, stock = #g.stock, waste = waste, found = g.found, moves = g.moves, result = g.result,
             won = g.won, played = g.played, three = g.three, base = g.base or 0, turn = -1 }
end

-- ------------------------------------------------------------------ client

local K = G.client
K.from_above = true
K.flat = true                 -- no card lifted to the eye under the cursor: all are in sight
K.above = { 1.1, 0.24, 72 }   -- nearer than the table's view from above, over the layout
local chosen: string? = nil   -- the card picked to move, as move's `from`
local grabbed = false          -- picked by the press still held: dragged if the cursor moves
local grab_at: { number }? = nil
local drag_moved = false
-- a pick let go on a place: kept where it was let go until the answer comes,
-- so it flies on from there
local dropped: { from: string, u: number, v: number, view: any, t: number, shake: boolean }? = nil
local SHAKE = 0.45  -- a pick let go where it may not go shakes this long, then goes back
local last_click: { what: string, t: number }? = nil

function K.hand(_v: any): { number }?
    return nil
end

function K.counts(_v: any): { number }?
    return nil
end

local CARRY = 24   -- the layer a dragged card rides at, over any column's
local COL_U = { -0.6, -0.4, -0.2, 0, 0.2, 0.4, 0.6 }
local ROW_V = 0.1

-- Where the card a pick names lies (frame u, v), as K.draw puts it.
local function pick_pos(v: any, w: string): (number, number)
    if w == "w" then
        local n = #(v.waste or {})
        return -0.43 + math.max(n - 1 - math.max(n - 3, 0), 0) * 0.035, ROW_V
    end
    local fs = string.match(w, "^f(%d)$")
    if fs then
        return 0.18 + (tonumber(fs) or 0) * 0.14, ROW_V
    end
    local col, k = string.match(w, "^t(%d)%.(%d+)$")
    local i, kk = tonumber(col or "") or 1, tonumber(k or "") or 1
    local vv = 0.3
    for j, c in (v.cols or {})[i] or {} do
        if j >= kk then
            break
        end
        vv += if c > 0 then 0.04 else 0.02
    end
    return COL_U[i], vv
end

function K.draw(D: any, v: any)
    local a = D.view_yaw
    local dr = dropped
    if dr and (if dr.shake then D.clock - dr.t > SHAKE else (dr.view ~= v or D.clock - dr.t > 0.6)) then
        dr, dropped = nil, nil
    end
    -- the stock and the turned cards
    if (v.stock or 0) > 0 then
        for l = 0, math.min(math.ceil(v.stock / 8), 4) - 1 do
            D.lie(0, a, -0.6, ROW_V, l, "stock")
        end
    else
        D.place(a, -0.6, ROW_V, "stock")
    end
    local w = v.waste or {}
    local hidden = math.max(#w - 3, 0)   -- the one under the three in sight
    D.source(a, -0.6, ROW_V)   -- turned cards come off the stock; the rest just appear
    for i, c in w do
        local last = i == #w
        if not (last and ((chosen == "w" and drag_moved and D.held) or (dr and dr.from == "w"))) then
            D.lie(c, a, -0.43 + math.max(i - 1 - hidden, 0) * 0.035, ROW_V, i, if last then "w" else nil,
                  last and chosen == "w")
        end
    end
    D.source()
    -- the foundations
    for s = 0, 3 do
        local u = 0.18 + s * 0.14
        local r = (v.found or {})[s] or 0
        if r > 0 then
            if r > 1 then
                D.lie((v.base or 0) + s * 13 + r - 1, a, u, ROW_V, 0)
            end
            if not ((chosen == `f{s}` and drag_moved and D.held) or (dr and dr.from == `f{s}`)) then
                D.lie((v.base or 0) + s * 13 + r, a, u, ROW_V, 2, `f{s}`, chosen == `f{s}`)
            end
        else
            D.place(a, u, ROW_V, `f{s}`)
        end
    end
    -- a pick being dragged: its cards under the cursor, not in their place
    local cu, cv = nil, nil
    if chosen and grabbed and D.held then
        cu, cv = D.cursor(a, CARRY)
        local g = grab_at
        if cu and cv then
            if g == nil then
                -- held where it was taken: the card keeps its place under the cursor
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
    if dr then   -- let go: still where it was let go
        dragging, moving, cu, cv = true, dr.from, dr.u, dr.v
        if dr.shake then   -- a no: side to side, dying away
            local e = D.clock - dr.t
            cu = (cu :: number) + math.sin(e * math.pi * 2 * 7) * 0.03 * (1 - e / SHAKE)
        end
    end
    -- the columns
    local sel_col, sel_k = 0, 0
    if moving then
        local c, k = string.match(moving, "^t(%d)%.(%d+)$")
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
                D.carry(c, a, cu :: number, (cv :: number) + (k - sel_k) * 0.04, CARRY + k - sel_k)
            else
                D.lie(c, a, COL_U[i], vv, k, if c > 0 then `t{i}.{k}` else nil, sel)
            end
            vv += if c > 0 then 0.04 else 0.02
        end
    end
    -- the turned card or a foundation's, dragged
    if dragging and (moving == "w" or string.match(moving or "", "^f%d$")) then
        local c = 0
        if moving == "w" then
            c = w[#w] or 0
        else
            local fs = tonumber(string.sub(moving :: string, 2)) or 0
            c = (v.base or 0) + fs * 13 + ((v.found or {})[fs] or 0)
        end
        if c > 0 then
            D.carry(c, a, cu :: number, cv :: number, CARRY)
        end
    end
end

-- The card a pick names, when it is the top of its pile.
local function top_card(v: any, w: string): number
    if w == "w" then
        local wl = v.waste or {}
        return wl[#wl] or 0
    end
    local col, k = string.match(w, "^t(%d)%.(%d+)$")
    local cl = (v.cols or {})[tonumber(col or "") or 0]
    if cl and tonumber(k or "") == #cl then
        return cl[#cl] or 0
    end
    return 0
end

function K.click(D: any, v: any, what: string): string?
    local w = string.match(what, "^([^:]+)") or what
    if w == "stock" then
        chosen = nil
        return "draw"
    end
    -- a double click on a card that can go up sends it to its foundation
    local lc = last_click
    last_click = { what = w, t = D.clock }
    if lc and lc.what == w and D.clock - lc.t < 0.4 then
        local c = top_card(v, w)
        if c > 0 and ((v.found or {})[L.suit(c)] or 0) == L.rank(c) - 1 then
            chosen, grabbed, last_click = nil, false, nil
            return `move {w} f`
        end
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

-- The cards a pick names: the first and how many.
local function pick_cards(v: any, w: string): (number, number)
    if w == "w" then
        local wl = v.waste or {}
        return wl[#wl] or 0, 1
    end
    local fs = string.match(w, "^f(%d)$")
    if fs then
        local n = tonumber(fs) or 0
        return (v.base or 0) + n * 13 + ((v.found or {})[n] or 0), 1
    end
    local col, k = string.match(w, "^t(%d)%.(%d+)$")
    local cl = (v.cols or {})[tonumber(col or "") or 0] or {}
    local kk = tonumber(k or "") or 1
    return cl[kk] or 0, #cl - kk + 1
end

-- A drop near a place the pick may go counts as on it: the nearest such
-- column (anywhere along it) or foundation within reach of the card's middle
-- at (pu, pv). The move's words, or nil for none near.
local function drop_near(v: any, from: string, pu: number, pv: number): string?
    local c, n = pick_cards(v, from)
    if c <= 0 then
        return nil
    end
    local best, near = nil, math.huge
    local src = tonumber(string.match(from, "^t(%d)%.") or "") or 0
    for j = 1, 7 do
        local cl = (v.cols or {})[j] or {}
        local t = cl[#cl] or 0
        local fits = if #cl == 0 then L.rank(c) == 13 else (t > 0 and L.red(t) ~= L.red(c) and L.rank(t) == L.rank(c) + 1)
        if j ~= src and fits then
            local _, top_v = pick_pos(v, `t{j}.{#cl}`)
            local du = math.abs(pu - COL_U[j])
            local dv = math.max(0.3 - pv, pv - (top_v + 0.04), 0)
            if du < 0.13 and dv < 0.2 and du + dv < near then
                best, near = `move {from} t{j}`, du + dv
            end
        end
    end
    local su = L.suit(c)
    if n == 1 and not string.match(from, "^f") and ((v.found or {})[su] or 0) == L.rank(c) - 1 then
        local du, dv = math.abs(pu - (0.18 + su * 0.14)), math.abs(pv - ROW_V)
        if du < 0.1 and dv < 0.15 and du + dv < near then
            best = `move {from} f`
        end
    end
    return best
end

-- The button up: a pick dragged away is dropped where the cursor is (a move
-- there, or back where it was); a pick not dragged waits for a second click.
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
        -- nowhere it may go near: a shake where it was let go, and back
        -- (let go on its own place it just goes back)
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
