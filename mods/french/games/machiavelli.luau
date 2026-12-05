--!strict
-- Machiavelli: two decks without jokers, for two, three or four. Thirteen
-- cards each. On your turn lay at least one card from your hand onto the
-- table -- as new melds, onto melds there, or taking the table's melds apart
-- and putting them together again any way you like, so long as every meld is
-- whole when you are done -- or draw a card. Sets: three or four of a rank,
-- all different suits; runs: three or more of a suit in a row, the ace low or
-- high. The first to empty the hand wins the hand; with the stock gone and
-- nobody able to play, the fewest cards. Three hands won win the match.

local L = require("../lib")

local G: any = {
    id = "machiavelli",
    title = "Machiavelli",
    choices = { { 2, "Machiavelli for two" }, { 3, "Machiavelli for three" }, { 4, "Machiavelli for four" } },
    rules = {
        "Machiavelli: how to play",
        "Two decks, no jokers. Thirteen cards each.",
        "Your turn: lay at least one card of your hand on the table, or draw a card.",
        "The melds on the table belong to nobody: take them apart and put them together again",
        "as you like, with your cards, so long as every meld is whole when you are done.",
        "Set: three or four cards of a rank, all of different suits.",
        "Run: three or more of a suit in a row; the ace below the two or above the king.",
        "The first to empty the hand wins it. With the stock gone and nobody able to play,",
        "the fewest cards win. Three hands won take the match.",
        "Click cards of your hand or of the table to pick them; click the felt to make a new meld",
        "of them, or the mark at the end of a meld to add them to it. Done when every meld is whole;",
        "Undo puts it all back; Draw, if you laid nothing, takes a card.",
    },
    server = {},
    client = {},
}

local WINS = 3

-- These cards, as a meld in order, or nil.
local function arrange(cards: { number }): { number }?
    if #cards < 3 then
        return nil
    end
    local r0, s0 = L.rank(cards[1]), L.suit(cards[1])
    local same_rank, same_suit = true, true
    for _, c in cards do
        same_rank = same_rank and L.rank(c) == r0
        same_suit = same_suit and L.suit(c) == s0
    end
    if same_rank then
        if #cards > 4 then
            return nil
        end
        local seen = {}
        for _, c in cards do
            if seen[L.suit(c)] then
                return nil
            end
            seen[L.suit(c)] = true
        end
        local out = table.clone(cards)
        table.sort(out, function(a: number, b: number): boolean return L.suit(a) < L.suit(b) end)
        return out
    end
    if not same_suit then
        return nil
    end
    for _, high in { false, true } do
        local at: { [number]: number } = {}
        local lo, hi, ok = 99, 0, true
        for _, c in cards do
            local p = if L.rank(c) == 1 and high then 14 else L.rank(c)
            ok = ok and at[p] == nil
            at[p] = c
            lo, hi = math.min(lo, p), math.max(hi, p)
        end
        if ok and hi - lo + 1 == #cards then
            local out = {}
            for p = lo, hi do
                table.insert(out, at[p])
            end
            return out
        end
    end
    return nil
end
G.arrange = arrange

local function find_melds(hand: { number }): { { number } }
    local left = table.clone(hand)
    local out = {}
    for s = 0, 3 do
        local at: { [number]: number } = {}
        for _, c in left do
            if L.suit(c) == s then
                at[L.rank(c)] = at[L.rank(c)] or c
            end
        end
        at[14] = at[1]
        local p = 1
        while p <= 14 do
            if at[p] then
                local q = p
                while q < 14 and at[q + 1] do
                    q += 1
                end
                if q - p >= 2 then
                    local run = {}
                    for k = p, math.min(q, p + 12) do
                        table.insert(run, at[k])
                    end
                    if arrange(run) then
                        for _, c in run do
                            L.remove(left, c)
                        end
                        table.insert(out, run)
                        -- the cards used are gone, the ace from both its places
                        for k = p, math.min(q, p + 12) do
                            at[k] = nil
                        end
                        if at[1] == nil or at[14] == nil then
                            at[1], at[14] = nil, nil
                        end
                    end
                end
                p = q + 1
            else
                p += 1
            end
        end
    end
    for r = 1, 13 do
        local by: { [number]: number } = {}
        for _, c in left do
            if L.rank(c) == r then
                by[L.suit(c)] = by[L.suit(c)] or c
            end
        end
        local set = {}
        for _, c in by do
            table.insert(set, c)
        end
        if #set >= 3 then
            for _, c in set do
                L.remove(left, c)
            end
            table.insert(out, set)
        end
    end
    return out
end

-- ------------------------------------------------------------------ server

local S = G.server

function S.start(T: any)
    local wins = {}
    for q = 0, T.n - 1 do
        wins[q] = 0
    end
    T.g = { wins = wins, dealer = math.random(T.n) - 1 }
    S.deal(T)
end

function S.deal(T: any)
    local g = T.g
    g.dealer = (g.dealer + 1) % T.n
    local d = L.deck(2, 0)
    L.shuffle(d)
    g.hands = {}
    for q = 0, T.n - 1 do
        g.hands[q] = {}
        for _ = 1, 13 do
            table.insert(g.hands[q], table.remove(d) :: number)
        end
    end
    g.stock, g.melds = d, {}
    g.turn, g.moves, g.passes, g.winner = (g.dealer + 1) % T.n, 0, 0, -1
    T.phase = "play"
end

local function end_hand(T: any, w: number)
    local g = T.g
    g.winner, g.turn = w, -1
    g.wins[w] += 1
    T.phase = if g.wins[w] >= WINS then "match" else "hand"
end

local function next_turn(T: any, q: number)
    local g = T.g
    g.moves += 1
    if #g.hands[q] == 0 then
        end_hand(T, q)
        return
    end
    if g.passes >= T.n then   -- the stock gone and nobody played a round: the fewest cards
        local best, bq = math.huge, q
        for p = 0, T.n - 1 do
            if #g.hands[p] < best then
                best, bq = #g.hands[p], p
            end
        end
        end_hand(T, bq)
        return
    end
    g.turn = (q + 1) % T.n
end

-- The table as these groups: every card on it still there, at least one from q's hand.
local function commit(T: any, q: number, groups: { { number } }): string?
    local g = T.g
    if g.turn ~= q then
        return "Not your turn"
    end
    local seen: { [number]: boolean } = {}
    local new = {}
    for _, gr in groups do
        local m = arrange(gr)
        if m == nil then
            return "Every meld must be whole: a set or a run of three or more"
        end
        for _, c in gr do
            if seen[c] then
                return "A card twice"
            end
            seen[c] = true
        end
        table.insert(new, m)
    end
    local on = {}
    for _, m in g.melds do
        for _, c in m do
            on[c] = true
            if not seen[c] then
                return "A card of the table is missing"
            end
        end
    end
    local from_hand = {}
    for c in seen do
        if not on[c] then
            if not table.find(g.hands[q], c) then
                return "Not your card"
            end
            table.insert(from_hand, c)
        end
    end
    if #from_hand == 0 then
        return "Lay at least one card of your hand"
    end
    for _, c in from_hand do
        L.remove(g.hands[q], c)
    end
    g.melds = new
    g.passes = 0
    next_turn(T, q)
    return nil
end

local function draw(T: any, q: number): string?
    local g = T.g
    if g.turn ~= q then
        return "Not your turn"
    end
    local c = table.remove(g.stock)
    if c then
        table.insert(g.hands[q], c)
        g.passes = 0
    else
        g.passes += 1
    end
    next_turn(T, q)
    return nil
end

function S.act(T: any, q: number, w: { string }): string?
    if w[1] == "draw" then
        return draw(T, q)
    elseif w[1] == "commit" then
        local groups = {}
        for _, part in string.split(w[2] or "", ";") do
            if part ~= "" then
                table.insert(groups, L.uncsv(part))
            end
        end
        return commit(T, q, groups)
    end
    return nil
end

function S.due(T: any): { number }
    local g = T.g
    return if g.turn >= 0 then { g.turn } else {}
end

-- The table plays without taking melds apart: its own melds, then single cards onto the table's.
function S.bot(T: any, q: number)
    local g = T.g
    local h = table.clone(g.hands[q])
    local groups = {}
    for _, m in g.melds do
        table.insert(groups, table.clone(m))
    end
    local played = false
    for _, m in find_melds(h) do
        for _, c in m do
            L.remove(h, c)
        end
        table.insert(groups, m)
        played = true
    end
    local again = true
    while again do
        again = false
        for _, c in table.clone(h) do
            for i, gr in groups do
                local try = table.clone(gr)
                table.insert(try, c)
                local m = arrange(try)
                if m then
                    groups[i] = m
                    L.remove(h, c)
                    played, again = true, true
                    break
                end
            end
        end
    end
    -- borrowing: a card the table can spare (its meld stays whole without it,
    -- taken off an end of a run or out of a set of four) to finish a pair of the hand
    local function spare(): { { number } }
        local out = {}
        for gi, gr in groups do
            if #gr >= 4 then
                local m = arrange(gr)
                local ends = if m and L.rank(m[1]) == L.rank(m[2]) then m else { (m or gr)[1], (m or gr)[#gr] }
                for _, x in ends do
                    local rest = table.clone(gr)
                    L.remove(rest, x)
                    if arrange(rest) then
                        table.insert(out, { gi, x })
                    end
                end
            end
        end
        return out
    end
    local borrowed = true
    local tries = 0
    while borrowed and #h >= 2 and tries < 10 do
        borrowed = false
        tries += 1
        local free = spare()
        for a = 1, #h do
            for b = a + 1, #h do
                for _, f in free do
                    if not borrowed and arrange({ h[a], h[b], f[2] }) then
                        local x, y = h[a], h[b]
                        L.remove(groups[f[1]], f[2])
                        groups[f[1]] = arrange(groups[f[1]]) or groups[f[1]]
                        table.insert(groups, arrange({ x, y, f[2] }) :: { number })
                        L.remove(h, x)
                        L.remove(h, y)
                        played, borrowed = true, true
                    end
                end
            end
        end
    end
    local why = if played then commit(T, q, groups) else nil
    if why then
        core.log(`french: machiavelli bot refused: {why}`)
    end
    if not played or why then
        draw(T, q)
    end
end

function S.check(T: any): string?
    local g = T.g
    local n = #g.stock
    for q = 0, T.n - 1 do
        n += #g.hands[q]
    end
    for _, m in g.melds do
        n += #m
        if arrange(m) == nil then
            return "a meld that is not one"
        end
    end
    return if n == 104 then nil else `{n} cards`
end

function S.view(T: any, me: number): any
    local g = T.g
    local counts = {}
    for q = 0, T.n - 1 do
        counts[q] = #g.hands[q]
    end
    return {
        hand = if me >= 0 then g.hands[me] else nil, counts = counts, melds = g.melds, stock = #g.stock,
        turn = g.turn, moves = g.moves, wins = g.wins, winner = g.winner, dealer = g.dealer,
    }
end

-- ------------------------------------------------------------------ client

local K = G.client
-- This player's turn being made: the table and the hand as they are being rearranged.
local work: any = nil

function K.hand(v: any): { number }?
    return v.hand
end

function K.counts(v: any): { number }?
    local out = {}
    for q, k in v.counts or {} do
        out[q + 1] = k
    end
    return out
end

local function key_of(v: any): string
    return `{v.moves or 0}:{v.turn or -1}`
end

local function current(D: any, v: any): any
    if v.turn ~= D.seat or D.seat < 0 then
        work = nil
        return nil
    end
    if work == nil or work.key ~= key_of(v) then
        local groups = {}
        for _, m in v.melds or {} do
            table.insert(groups, table.clone(m))
        end
        work = { key = key_of(v), groups = groups, hand = table.clone(v.hand or {}) }
    end
    if #D.s.hand ~= #work.hand then   -- the table told again mid-turn: the hand as it is being made
        D.set_hand(work.hand)
    end
    return work
end

local function picked_all(D: any): { number }
    local out = {}
    for c in D.picked do
        table.insert(out, c)
    end
    return out
end

-- The picked cards into group i (nil: a new one), out of wherever they were.
local function move(D: any, w: any, i: number?)
    local cards = picked_all(D)
    if #cards == 0 then
        return
    end
    local dest: { number }
    if i then
        dest = w.groups[i]
    else
        dest = {}
        table.insert(w.groups, dest)
    end
    for _, c in cards do
        if not table.find(dest, c) then
            if not L.remove(w.hand, c) then
                for _, gr in w.groups do
                    if gr ~= dest and L.remove(gr, c) then
                        break
                    end
                end
            end
            table.insert(dest, c)
        end
    end
    local kept = {}
    for _, gr in w.groups do
        if #gr > 0 then
            local m = arrange(gr)
            table.insert(kept, m or gr)
        end
    end
    w.groups = kept
    w.changed = true
    for c in D.picked do
        D.picked[c] = nil
    end
    D.set_hand(w.hand)
end

local function slot(i: number, k: number): (number, number)
    local col, row = (i - 1) % 4, (i - 1) // 4
    return -0.6 + col * 0.4 - math.min(k, 13) * 0.0125 + 0.05, -0.1 + row * 0.16
end

function K.draw(D: any, v: any)
    local a = D.view_yaw
    local w = current(D, v)
    local groups = if w then w.groups else (v.melds or {})
    if (v.stock or 0) > 0 then
        for l = 0, math.min(math.ceil(v.stock / 15), 5) - 1 do
            D.lie(0, a, 0.75, -0.5, l, if w then "stock" else nil)
        end
    end
    for i, gr in groups do
        local u0, v0 = slot(i, #gr)
        for j, c in gr do
            D.lie(c, a, u0 + (j - 1) * 0.025, v0, j, if w then `c{i}` else nil, w ~= nil and D.picked[c] == true)
        end
        if w then
            local ue = u0 + #gr * 0.025 + 0.06
            D.spot(a, ue, v0, `g{i}`, 0.05, D.ch)
            local x, y, z = D.at(a, ue, v0)
            local ok = arrange(gr) ~= nil
            core.render.box(x, y + 0.004, z, 0.03, 0.008, 0.03, if ok then 60 else 220, if ok then 180 else 40, 60, 255)
        end
    end
end

function K.click(D: any, v: any, what: string): string?
    local w = current(D, v)
    if w == nil then
        return nil
    end
    if what == "stock" or string.match(what, "^stock") then
        return if not w.changed then "draw" else nil
    end
    local gi = string.match(what, "^g(%d+)")
    if gi then
        move(D, w, tonumber(gi))
        return nil
    end
    local c = tonumber(string.match(what, ":(%d+)$") or "")
    if string.match(what, "^c%d+:") and c then
        D.picked[c] = if D.picked[c] then nil else true
        return nil
    end
    if what == "felt" then
        move(D, w, nil)
    end
    return nil
end

local function all_whole(w: any): boolean
    for _, gr in w.groups do
        if arrange(gr) == nil then
            return false
        end
    end
    return true
end

function K.button(D: any, v: any, id: string): string?
    local w = current(D, v)
    if w == nil then
        return nil
    end
    if id == "undo" then
        work = nil
        for c in D.picked do
            D.picked[c] = nil
        end
        D.set_hand(v.hand or {})
        return nil
    elseif id == "draw" then
        return "draw"
    elseif id == "done" then
        local parts = {}
        for _, gr in w.groups do
            table.insert(parts, L.csv(gr))
        end
        return `commit {table.concat(parts, ";")}`
    end
    return nil
end

function K.hud(D: any, v: any): (string, string?)
    D.labels(function(q: number): string
        local k = (v.counts or {})[q] or 0
        return `{D.who(q)}: {k} cards`
    end, v.turn)
    D.scores(`Machiavelli: {WINS} hands win, stock {v.stock or 0}`, D.each(function(q: number): any
        return (v.wins or {})[q] or 0
    end))
    if D.s.phase == "hand" or D.s.phase == "match" then
        local lines = { if v.winner == D.seat then "You win the hand" else `{D.who(v.winner or 0)} wins the hand` }
        if D.s.phase == "match" then
            table.insert(lines, `Match over, winner: {D.who(v.winner or 0)}`)
        end
        D.summary(lines)
        return "", nil
    end
    local w = current(D, v)
    if w == nil then
        return if (v.turn or -1) >= 0 then `Turn: {D.who(v.turn)}` else "", nil
    end
    local laid = #(v.hand or {}) - #w.hand
    if not w.changed then
        D.button("draw", if (v.stock or 0) > 0 then "Draw" else "Pass")
    else
        if laid > 0 and all_whole(w) then
            D.button("done", "Done")
        end
        D.button("undo", "Undo")
    end
    if w.changed and not all_whole(w) then
        return "A meld is not whole yet (the red marks)", nil
    end
    return if laid > 0 then `{laid} card(s) laid: Done, or go on` else "Your turn: lay cards on the table, or draw", nil
end

G.find_melds = find_melds
return G
