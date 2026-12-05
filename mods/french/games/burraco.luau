--!strict
-- Burraco: two decks and four jokers, for two, three or four (in pairs,
-- partners facing). Eleven cards each, and as many pozzetti of eleven as
-- there are sides. On your turn draw one card from the stock, or take all
-- the discards; lay down and add to your side's melds; discard one.
--   Melds   a set: three or more of a rank; a run: three or more of a suit in
--           a row, the ace low or high. At most one wild card in a meld: a
--           joker, or a two (a pinella) -- a two in its own place in a run is
--           not wild.
--   Burraco a meld of seven or more: clean (no wild card) 200, dirty 100.
--   Pozzetto when your side's hand first empties, the side takes its
--           pozzetto: laid out to the last card, you go on with it; with a
--           discard, it is your hand for the next turn.
--   Closing with the pozzetto taken and a burraco made, discard your last
--           card (not a wild one): 100 more. A stock run out ends the hand
--           as it is.
-- A hand scores what each side laid down (joker 30, two 20, ace 15, eight to
-- king 10, three to seven 5) and its burraco, less what is left in hand and
-- 100 for a pozzetto never taken. First to 2005.

local L = require("../lib")

local G: any = {
    id = "burraco",
    title = "Burraco",
    choices = { { 4, "Burraco for four, in pairs" }, { 2, "Burraco for two" }, { 3, "Burraco for three" } },
    rules = {
        "Burraco: how to play",
        "Two decks and four jokers. Eleven cards each; in four, partners face each other.",
        "On your turn: draw one card from the stock, or take all the discards;",
        "lay down melds, add to your side's melds, and discard one card.",
        "Set: three or more cards of a rank. Run: three or more of a suit in a row, the ace low or high.",
        "At most one wild card in a meld: a joker or a two. A two in its own place in a run is not wild.",
        "A meld of seven or more is a burraco: clean (no wild card) 200 points, dirty 100.",
        "When your side's hand first empties you take your pozzetto, eleven more cards:",
        "laid out to the last card you go on with it; emptied with a discard, it waits for your next turn.",
        "To close you need the pozzetto and a burraco: discard your last card (not a wild one), 100 more.",
        "Cards laid down score: joker 30, two 20, ace 15, eight to king 10, three to seven 5;",
        "what is left in hand counts against, and a pozzetto never taken costs 100.",
        "If the stock runs out the hand ends as it is. First to 2005 wins.",
        "Pick cards and click the felt to lay them down, a meld of yours to add them,",
        "the discards to discard one. On your draw, the stock or the discards.",
    },
    server = {},
    client = {},
}

local TARGET = 2005

local function wildish(c: number): boolean
    return L.joker(c) or L.rank(c) == 2
end

local function points(c: number): number
    if L.joker(c) then
        return 30
    end
    local r = L.rank(c)
    return if r == 2 then 20 elseif r == 1 then 15 elseif r >= 8 then 10 else 5
end

-- The cards laid out as a meld, in order, or nil; and whether no card in it is wild.
local function arrange(cards: { number }): ({ number }?, boolean)
    if #cards < 3 then
        return nil, false
    end
    -- a set: the naturals all one rank (not two), one wild at most
    local nat, wild = {}, {}
    for _, c in cards do
        table.insert(if wildish(c) then wild else nat, c)
    end
    if #nat > 0 and #wild <= 1 then
        local r = L.rank(nat[1])
        local same = true
        for _, c in nat do
            same = same and L.rank(c) == r
        end
        if same then
            table.sort(nat, function(a: number, b: number): boolean return L.suit(a) < L.suit(b) end)
            for _, w in wild do
                table.insert(nat, w)
            end
            return nat, #wild == 0
        end
    end
    -- a run: every card but the jokers and the twos of one suit
    local suit = -1
    for _, c in cards do
        if not wildish(c) then
            if suit < 0 then
                suit = L.suit(c)
            elseif L.suit(c) ~= suit then
                return nil, false
            end
        end
    end
    if suit < 0 then
        return nil, false
    end
    for _, two_natural in { true, false } do
        for _, high in { false, true } do
            local at: { [number]: number } = {}
            local w: { number } = {}
            local ok, used_two = true, false
            for _, c in cards do
                if L.joker(c) or (L.rank(c) == 2 and (L.suit(c) ~= suit or not two_natural or used_two)) then
                    table.insert(w, c)
                else
                    if L.rank(c) == 2 then
                        used_two = true
                    end
                    local p = if L.rank(c) == 1 and high then 14 else L.rank(c)
                    if at[p] then
                        ok = false
                    end
                    at[p] = c
                end
            end
            if ok and #w <= 1 then
                local lo, hi = 99, 0
                for p in at do
                    lo, hi = math.min(lo, p), math.max(hi, p)
                end
                local gaps = hi - lo + 1
                for _ in at do
                    gaps -= 1
                end
                if gaps <= #w and hi - lo + 1 + (#w - gaps) <= 14 then
                    local top = hi
                    if #w > gaps then   -- the wild at an end: above if there is room
                        if hi < (if high then 14 else 13) then
                            top = hi + 1
                        elseif lo > (if high then 2 else 1) then
                            lo -= 1
                        else
                            ok = false
                        end
                    end
                    if ok then
                        local out = {}
                        for p = lo, top do
                            table.insert(out, at[p] or w[1])
                        end
                        return out, #w == 0
                    end
                end
            end
        end
    end
    return nil, false
end
G.arrange = arrange

-- The melds a hand holds, found greedily: runs, sets, then a wild to finish a pair.
local function find_melds(hand: { number }, wilds_ok: boolean?): { { number } }
    local left = table.clone(hand)
    local out = {}
    local function take(cards: { number }): boolean
        local m = arrange(cards)
        if m == nil then
            return false
        end
        for _, c in cards do
            L.remove(left, c)
        end
        table.insert(out, m)
        return true
    end
    for s = 0, 3 do
        local at: { [number]: number } = {}
        for _, c in left do
            if not L.joker(c) and L.suit(c) == s and (L.rank(c) ~= 2 or at[2] == nil) then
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
                    for k = p, q do
                        if not (k == 14 and p == 1) then
                            table.insert(run, at[k])
                        end
                    end
                    if take(run) then
                        -- the cards used are gone, the ace from both its places
                        for k = p, q do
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
        if r ~= 2 then
            local set = {}
            for _, c in left do
                if not L.joker(c) and L.rank(c) == r then
                    table.insert(set, c)
                end
            end
            if #set >= 3 then
                take(set)
            end
        end
    end
    local wilds = {}
    for _, c in left do
        if wildish(c) and wilds_ok ~= false then
            table.insert(wilds, c)
        end
    end
    for _, w in wilds do
        local done = false
        for a = 1, #left do
            for b = a + 1, #left do
                local x, y = left[a], left[b]
                if not done and not wildish(x) and not wildish(y) and x ~= w and y ~= w and arrange({ x, y, w }) then
                    take({ x, y, w })
                    done = true
                end
            end
        end
    end
    return out
end

-- ------------------------------------------------------------------ server

local S = G.server

local function side(T: any, q: number): number
    return if T.n == 4 then q % 2 else q
end

local function sides(T: any): number
    return if T.n == 4 then 2 else T.n
end

function S.start(T: any)
    local score = {}
    for t = 0, sides(T) - 1 do
        score[t] = 0
    end
    T.g = { score = score, dealer = math.random(T.n) - 1 }
    S.deal(T)
end

function S.deal(T: any)
    local g = T.g
    g.dealer = (g.dealer + 1) % T.n
    local d = L.deck(2, 4)
    L.shuffle(d)
    g.hands = {}
    for q = 0, T.n - 1 do
        g.hands[q] = {}
        for _ = 1, 11 do
            table.insert(g.hands[q], table.remove(d) :: number)
        end
    end
    g.pozzi, g.melds, g.took = {}, {}, {}
    for t = 0, sides(T) - 1 do
        local p = {}
        for _ = 1, 11 do
            table.insert(p, table.remove(d) :: number)
        end
        g.pozzi[t] = p
        g.melds[t] = {}
        g.took[t] = false
    end
    g.pile = { table.remove(d) :: number }
    g.stock = d
    g.step, g.turn, g.closer, g.sum, g.wait = "draw", (g.dealer + 1) % T.n, -1, {}, {}
    T.phase = "play"
end

local function has_burraco(g: any, t: number): boolean
    for _, m in g.melds[t] do
        if #m >= 7 then
            return true
        end
    end
    return false
end

local function holds(h: { number }, cards: { number }): boolean
    local seen = {}
    for _, c in cards do
        if seen[c] or not table.find(h, c) then
            return false
        end
        seen[c] = true
    end
    return #cards > 0
end

local function end_hand(T: any, closer: number)
    local g = T.g
    g.closer = closer
    g.sum = {}
    for t = 0, sides(T) - 1 do
        local laid, bonus, minus = 0, 0, 0
        for _, m in g.melds[t] do
            for _, c in m do
                laid += points(c)
            end
            if #m >= 7 then
                local _, clean = arrange(m)
                bonus += if clean then 200 else 100
            end
        end
        for q = 0, T.n - 1 do
            if side(T, q) == t then
                for _, c in g.hands[q] do
                    minus += points(c)
                end
            end
        end
        if not g.took[t] then
            minus += 100
        end
        if closer >= 0 and side(T, closer) == t then
            bonus += 100
        end
        g.sum[t] = { laid, bonus, minus }
        g.score[t] += laid + bonus - minus
    end
    g.turn, g.step = -1, "over"
    local top, best = -math.huge, -1
    for t = 0, sides(T) - 1 do
        if g.score[t] > top then
            top, best = g.score[t], t
        end
    end
    T.phase = if top >= TARGET then "match" else "hand"
    g.winner = best
end

-- The side takes its pozzetto into q's hand.
local function pozzetto(g: any, T: any, q: number)
    local t = side(T, q)
    g.took[t] = true
    for _, c in g.pozzi[t] do
        table.insert(g.hands[q], c)
    end
    g.pozzi[t] = {}
end

local function next_turn(T: any, q: number)
    local g = T.g
    g.turn, g.step = (q + 1) % T.n, "draw"
    if g.wait[g.turn] then   -- emptied with a discard last turn: the pozzetto now
        g.wait[g.turn] = nil
        pozzetto(g, T, g.turn)
    end
end

local function draw(T: any, q: number, from: string): string?
    local g = T.g
    if g.step ~= "draw" or g.turn ~= q then
        return "Not your draw"
    end
    if from == "P" then
        if #g.pile == 0 then
            return "No discards to take"
        end
        for _, c in g.pile do
            table.insert(g.hands[q], c)
        end
        g.pile = {}
    else
        local c = table.remove(g.stock)
        if c == nil then
            end_hand(T, -1)
            return nil
        end
        table.insert(g.hands[q], c)
    end
    g.step = "meld"
    return nil
end

-- After laying out: an empty hand takes the pozzetto, or may not be.
local function after_lay(T: any, q: number)
    local g = T.g
    if #g.hands[q] == 0 then
        pozzetto(g, T, q)
    end
end

local function can_empty(g: any, T: any, q: number): boolean
    return not g.took[side(T, q)]
end

-- Laying these cards (making meld m, as `burraco` says) leaves a hand that
-- can still end the turn: emptied only before the pozzetto; with it, one card
-- left only to close on (a burraco made, the card not wild), else two.
local function leaves_ok(g: any, T: any, q: number, cards: { number }, burraco: boolean): string?
    local left = #g.hands[q] - #cards
    if not g.took[side(T, q)] then
        return nil
    end
    if left == 0 then
        return "Keep a card to discard"
    end
    if left == 1 then
        local rest = table.clone(g.hands[q])
        for _, c in cards do
            L.remove(rest, c)
        end
        if not (burraco or has_burraco(g, side(T, q))) or wildish(rest[1]) then
            return "Keep two cards: one alone could only close, and closing needs a burraco"
        end
    end
    return nil
end

local function meld(T: any, q: number, cards: { number }): string?
    local g = T.g
    if g.step ~= "meld" or g.turn ~= q then
        return "Draw first"
    end
    if not holds(g.hands[q], cards) then
        return "Not your cards"
    end
    local m = arrange(cards)
    if m == nil then
        return "That is not a meld: a set or a run, one wild card at most"
    end
    local why = leaves_ok(g, T, q, cards, #m >= 7)
    if why then
        return why
    end
    for _, c in cards do
        L.remove(g.hands[q], c)
    end
    table.insert(g.melds[side(T, q)], m)
    after_lay(T, q)
    return nil
end

local function attach(T: any, q: number, i: number, cards: { number }): string?
    local g = T.g
    if g.step ~= "meld" or g.turn ~= q then
        return "Draw first"
    end
    local mine = g.melds[side(T, q)]
    if mine[i] == nil or not holds(g.hands[q], cards) then
        return "Not your cards"
    end
    local all = table.clone(mine[i])
    for _, c in cards do
        table.insert(all, c)
    end
    local m = arrange(all)
    if m == nil then
        return "Those cards do not go on that meld"
    end
    local why = leaves_ok(g, T, q, cards, #m >= 7)
    if why then
        return why
    end
    for _, c in cards do
        L.remove(g.hands[q], c)
    end
    mine[i] = m
    after_lay(T, q)
    return nil
end

local function discard(T: any, q: number, c: number): string?
    local g = T.g
    if g.step ~= "meld" or g.turn ~= q then
        return "Draw first"
    end
    if not table.find(g.hands[q], c) then
        return "Not your card"
    end
    local t = side(T, q)
    if #g.hands[q] == 1 and g.took[t] then
        if not has_burraco(g, t) then
            return "To close you need a burraco: keep a card"
        end
        if wildish(c) then
            return "You may not close by discarding a wild card"
        end
    end
    L.remove(g.hands[q], c)
    table.insert(g.pile, c)
    if #g.hands[q] == 0 then
        if g.took[t] then
            end_hand(T, q)
            return nil
        end
        g.took[t] = true          -- taken now, into the hand at the next turn
        g.wait[q] = true
    end
    next_turn(T, q)
    return nil
end

function S.act(T: any, q: number, w: { string }): string?
    local a = w[1]
    if a == "draw" then
        return draw(T, q, w[2] or "S")
    elseif a == "meld" then
        return meld(T, q, L.uncsv(w[2]))
    elseif a == "attach" then
        return attach(T, q, tonumber(w[2]) or 0, L.uncsv(w[3]))
    elseif a == "discard" then
        return discard(T, q, tonumber(w[2]) or 0)
    end
    return nil
end

function S.due(T: any): { number }
    local g = T.g
    return if g.turn >= 0 then { g.turn } else {}
end

local function useful(g: any, T: any, q: number, c: number): boolean
    for _, m in g.melds[side(T, q)] do
        local all = table.clone(m)
        table.insert(all, c)
        if arrange(all) then
            return true
        end
    end
    local h = table.clone(g.hands[q])
    table.insert(h, c)
    for _, m in find_melds(h) do
        if table.find(m, c) then
            return true
        end
    end
    return false
end

function S.bot(T: any, q: number)
    local g = T.g
    local t = side(T, q)
    if g.step == "draw" then
        local top = g.pile[#g.pile]
        draw(T, q, if top and #g.pile <= 8 and not wildish(top) and useful(g, T, q, top) then "P" else "S")
        return
    end
    -- lay down what it can, keeping a card unless the hand may empty
    local again = true
    local rounds = 0
    while again and T.phase == "play" and g.step == "meld" and rounds < 30 do
        again = false
        rounds += 1
        -- wild cards kept for a burraco, but for a short hand
        for _, m in find_melds(g.hands[q], #g.hands[q] <= 6) do
            if (#g.hands[q] > #m or can_empty(g, T, q)) and meld(T, q, m) == nil then
                again = true
                break
            end
        end
        if not again then
            for _, c in table.clone(g.hands[q]) do
                for i in g.melds[t] do
                    local wild_ok = not wildish(c) or #g.melds[t][i] >= 6 or #g.hands[q] <= 4
                    if wild_ok and (#g.hands[q] > 1 or can_empty(g, T, q)) and attach(T, q, i, { c }) == nil then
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
    if T.phase ~= "play" or g.step ~= "meld" then
        return
    end
    -- discard what it needs least
    local h = g.hands[q]
    local function keep(c: number): number
        if wildish(c) then
            return 1000
        end
        local k = 0
        for _, d in h do
            if d ~= c and not wildish(d) then
                if L.rank(d) == L.rank(c) then
                    k += 8
                elseif L.suit(d) == L.suit(c) and math.abs(L.rank(d) - L.rank(c)) <= 2 then
                    k += 6
                end
            end
        end
        -- a card the others could put on their melds is a gift
        for o, ms in g.melds do
            if o ~= t then
                for _, m in ms do
                    local all = table.clone(m)
                    table.insert(all, c)
                    if arrange(all) then
                        k += 20
                    end
                end
            end
        end
        return k - points(c) / 10
    end
    local best, bk = h[1], math.huge
    for _, c in h do
        local k = keep(c)
        if k < bk then
            best, bk = c, k
        end
    end
    if discard(T, q, best) ~= nil then
        for _, c in h do
            if discard(T, q, c) == nil then
                return
            end
        end
    end
end

function S.check(T: any): string?
    local g = T.g
    local n = #g.stock + #g.pile
    for q = 0, T.n - 1 do
        n += #g.hands[q]
    end
    for t = 0, sides(T) - 1 do
        n += #g.pozzi[t]
        for _, m in g.melds[t] do
            n += #m
            if arrange(m) == nil then
                return "a meld that is not one"
            end
        end
    end
    return if n == 108 then nil else `{n} cards`
end

function S.view(T: any, me: number): any
    local g = T.g
    local counts = {}
    for q = 0, T.n - 1 do
        counts[q] = #g.hands[q]
    end
    local pozzi = {}
    for t = 0, sides(T) - 1 do
        pozzi[t] = #g.pozzi[t] > 0
    end
    return {
        hand = if me >= 0 then g.hands[me] else nil, counts = counts, melds = g.melds, pile = g.pile,
        stock = #g.stock, pozzi = pozzi, took = g.took, turn = g.turn, step = g.step, score = g.score,
        sum = g.sum, closer = g.closer, winner = g.winner, dealer = g.dealer, sides = sides(T),
        side = if me >= 0 then side(T, me) else 0,
    }
end

-- ------------------------------------------------------------------ client

local K = G.client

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

-- Where the melds of side t lie: the frame turned toward that side, and a slot in it.
local function side_yaw(D: any, v: any, t: number): number
    if (v.sides or 2) == 2 and D.n == 4 then
        return if t == (v.side or 0) then D.view_yaw else D.view_yaw + math.pi
    end
    return D.yaw(t)
end

local SLOT = { { -0.42, 0.16 }, { 0.02, 0.16 }, { 0.44, 0.16 }, { -0.42, 0.36 }, { 0.02, 0.36 }, { 0.44, 0.36 },
               { -0.42, 0.56 }, { 0.02, 0.56 }, { 0.44, 0.56 } }

function K.draw(D: any, v: any)
    local a = D.table_yaw
    -- the stock, the pozzetti, the discards
    if (v.stock or 0) > 0 then
        for l = 0, math.min(math.ceil(v.stock / 15), 5) - 1 do
            D.lie(0, D.view_yaw, -0.1, -0.02, l, "stock")
        end
    else
        D.place(D.view_yaw, -0.1, -0.02, "stock")
    end
    local k = 0
    for _, has in v.pozzi or {} do
        if has then
            D.lie(0, D.view_yaw + math.pi / 2, -0.32 + k * 0.03, -0.02 + k * 0.03, 1 + k)
            k += 1
        end
    end
    local pile = v.pile or {}
    if #pile == 0 then
        D.place(D.view_yaw, 0.1, -0.02, "pile")
    end
    for i, c in pile do
        D.lie(c, D.view_yaw, 0.1 + (i - #pile) * 0.018, -0.02, i, if i == #pile then "pile" else nil)
    end
    -- the melds
    for t, ms in v.melds or {} do
        local ya = side_yaw(D, v, t)
        for i, m in ms do
            local sl = SLOT[(i - 1) % #SLOT + 1]
            local step = math.min(0.022, 0.32 / math.max(#m - 1, 1))
            for j, c in m do
                D.lie(c, ya, sl[1] + (j - (#m + 1) / 2) * step, sl[2] + (if i > #SLOT then 0.05 else 0), j,
                      if t == (v.side or -1) then `meld{i}` else nil)
            end
        end
    end
    local _ = a
end

function K.click(D: any, v: any, what: string): string?
    if v.turn ~= D.seat then
        return nil
    end
    local n = string.match(what, "^meld(%d+):")
    local kind = if n then "meld" else string.match(what, "^(%a+)")
    local list = D.picked_list()
    if v.step == "draw" then
        if kind == "stock" then
            return "draw S"
        elseif kind == "pile" then
            return "draw P"
        end
        return nil
    end
    if kind == "pile" or kind == "stock" then
        if #list == 1 then
            return `discard {list[1]}`
        end
        D.notice("Pick one card to discard")
    elseif kind == "meld" and #list > 0 then
        return `attach {n} {L.csv(list)}`
    elseif kind == "felt" and #list >= 3 then
        return `meld {L.csv(list)}`
    end
    return nil
end

function K.button(_D: any, _v: any, _id: string): string?
    return nil
end

local function side_name(D: any, v: any, t: number): string
    if (v.sides or 2) == 2 and D.n == 4 then
        return if t == (v.side or 0) and D.seat >= 0 then "Your side" else (if D.seat >= 0 then "The others" else `Side {t + 1}`)
    end
    return D.who(t)
end

function K.hud(D: any, v: any): (string, string?)
    D.labels(function(q: number): string
        local k = (v.counts or {})[q] or 0
        return if q == v.dealer then `{D.who(q)}: {k} cards, dealer` else `{D.who(q)}: {k} cards`
    end, v.turn)
    local values = {}
    for t = 0, (v.sides or 2) - 1 do
        table.insert(values, { side_name(D, v, t), (v.score or {})[t] or 0 })
    end
    D.scores("Burraco: to 2005", values)
    if v.step == "over" then
        local lines = { if (v.closer or -1) >= 0 then `Closed by {D.who(v.closer)}` else "The stock ran out: nobody closed" }
        for t = 0, (v.sides or 2) - 1 do
            local s = (v.sum or {})[t] or { 0, 0, 0 }
            table.insert(lines, `{side_name(D, v, t)}: laid {s[1]}, bonus {s[2]}, less {s[3]}, now {(v.score or {})[t] or 0}`)
        end
        if D.s.phase == "match" then
            table.insert(lines, `Match over, winner: {side_name(D, v, v.winner or 0)}`)
        end
        D.summary(lines)
        return "", nil
    end
    if v.turn ~= D.seat then
        return if (v.turn or -1) >= 0 then `Turn: {D.who(v.turn)}` else "", nil
    end
    if v.step == "draw" then
        return "Your turn: draw from the stock, or take all the discards", nil
    end
    local list = D.picked_list()
    if #list == 0 then
        return "Lay down melds or add to yours, then discard one card", nil
    elseif #list == 1 then
        return "One card: click the discards to discard it, or a meld of yours to add it", nil
    end
    local m = arrange(list)
    if m then
        return `{#list} cards: click the felt to lay them down`, nil
    end
    return `{#list} cards: not a meld yet, but they may go on a meld of yours`, nil
end

G.find_melds = find_melds
return G
