--!strict
-- Canasta, classic: two decks and four jokers, for four in pairs (partners
-- facing), or two. Eleven cards each (fifteen for two). Melds are sets only:
-- three or more of a rank, two natural cards at least and three wild ones at
-- most (jokers and twos). Seven cards make a canasta: natural 500, mixed 300.
-- Red threes are laid out at once for 100 each (800 all four) and a card
-- drawn in their place; black threes block the discards and are laid down
-- only when going out. On your turn draw from the stock, or take all the
-- discards by laying down their top card at once: with two natural cards of
-- its rank from your hand, or (the pile not frozen, your side open) one
-- natural and a wild card, or onto your side's meld of that rank. A wild card
-- in the discards freezes them; so does a side that has not opened. A side's
-- first melds must be worth 50 together (15 while its score is under 0, 90
-- from 1500, 120 from 3000). With a canasta you may go out: 100 more. First
-- to 5000.

local L = require("../lib")

local G: any = {
    id = "canasta",
    title = "Canasta",
    choices = { { 4, "Canasta for four, in pairs" }, { 2, "Canasta for two" } },
    rules = {
        "Canasta: how to play",
        "Two decks and four jokers; in four, partners face each other. Eleven cards each, fifteen for two.",
        "Melds are three or more cards of a rank: two natural cards at least, three wild ones at most.",
        "Jokers and twos are wild. Seven cards make a canasta: natural 500, mixed 300.",
        "Red threes are laid out at once, 100 each, and replaced. Black threes block the discards.",
        "Your turn: draw from the stock, or take all the discards by melding their top card at once,",
        "with two naturals of its rank from your hand, or one natural and a wild card, or onto your meld.",
        "A wild card among the discards freezes them: then only two naturals take them.",
        "Your side's first melds must be worth 50 (15 below zero, 90 from 1500, 120 from 3000).",
        "Values: joker 50, two and ace 20, king to eight 10, seven to three 5.",
        "With a canasta your side may go out: meld or discard your last card, 100 more.",
        "A hand scores what each side laid down and its bonuses, less what is left in hand.",
        "If the stock runs out the hand ends. First to 5000 wins.",
        "Pick cards and click the felt to lay them down (several ranks at once make several melds),",
        "a meld of yours to add them, the discards to discard one or to take them with the cards picked.",
    },
    server = {},
    client = {},
}

local TARGET = 5000

local function wild(c: number): boolean
    return L.joker(c) or L.rank(c) == 2
end

local function red3(c: number): boolean
    return not L.joker(c) and L.rank(c) == 3 and L.suit(c) <= 1
end

local function black3(c: number): boolean
    return not L.joker(c) and L.rank(c) == 3 and L.suit(c) >= 2
end

local function points(c: number): number
    if L.joker(c) then
        return 50
    end
    local r = L.rank(c)
    return if r == 2 or r == 1 then 20 elseif r >= 8 then 10 elseif r == 3 and red3(c) then 100 else 5
end

-- A meld: { rank, cards... } is valid?
local function valid(cards: { number }, going_out: boolean?): (number?, boolean)
    if #cards < 3 then
        return nil, false
    end
    local nat, w, r = 0, 0, -1
    for _, c in cards do
        if wild(c) then
            w += 1
        else
            if r < 0 then
                r = L.rank(c)
            elseif L.rank(c) ~= r then
                return nil, false
            end
            nat += 1
        end
    end
    if r < 0 or nat < 2 or w > 3 or red3(cards[1]) then
        return nil, false
    end
    if r == 3 then
        for _, c in cards do
            if red3(c) then
                return nil, false
            end
        end
        if w > 0 or not going_out then
            return nil, false
        end
    end
    return r, w == 0
end

-- The cards picked, as melds: the naturals by rank, the wild ones to the
-- groups that need them, the rest to the first.
local function groups(cards: { number }): { { number } }?
    local by: { [number]: { number } } = {}
    local order: { number } = {}
    local wilds: { number } = {}
    for _, c in cards do
        if wild(c) then
            table.insert(wilds, c)
        else
            local r = L.rank(c)
            if by[r] == nil then
                by[r] = {}
                table.insert(order, r)
            end
            table.insert(by[r], c)
        end
    end
    local out: { { number } } = {}
    for _, r in order do
        local gr = by[r]
        while #gr < 3 and #wilds > 0 do
            table.insert(gr, table.remove(wilds) :: number)
        end
        table.insert(out, gr)
    end
    while #wilds > 0 and #out > 0 do
        local placed = false
        for _, gr in out do
            local w = 0
            for _, c in gr do
                w += if wild(c) then 1 else 0
            end
            if w < 3 and #wilds > 0 then
                table.insert(gr, table.remove(wilds) :: number)
                placed = true
            end
        end
        if not placed then
            return nil
        end
    end
    if #wilds > 0 then
        return nil
    end
    return out
end

local function minimum(score: number): number
    return if score < 0 then 15 elseif score < 1500 then 50 elseif score < 3000 then 90 else 120
end

-- ------------------------------------------------------------------ server

local S = G.server

local function side(T: any, q: number): number
    return if T.n == 4 then q % 2 else q
end

function S.start(T: any)
    T.g = { score = { [0] = 0, 0 }, dealer = math.random(T.n) - 1 }
    S.deal(T)
end

-- Red threes out of q's hand onto the side's, a card drawn for each.
local function lay_reds(g: any, T: any, q: number)
    local again = true
    while again do
        again = false
        for _, c in table.clone(g.hands[q]) do
            if red3(c) then
                L.remove(g.hands[q], c)
                table.insert(g.reds[side(T, q)], c)
                local d = table.remove(g.stock)
                if d then
                    table.insert(g.hands[q], d)
                end
                again = true
            end
        end
    end
end

function S.deal(T: any)
    local g = T.g
    g.dealer = (g.dealer + 1) % T.n
    local d = L.deck(2, 4)
    L.shuffle(d)
    local each = if T.n == 4 then 11 else 15
    g.hands = {}
    for q = 0, T.n - 1 do
        g.hands[q] = {}
        for _ = 1, each do
            table.insert(g.hands[q], table.remove(d) :: number)
        end
    end
    g.stock = d
    g.melds, g.reds, g.opened = { [0] = {}, {} }, { [0] = {}, {} }, { [0] = false, false }
    for q = 0, T.n - 1 do
        lay_reds(g, T, q)
    end
    -- the first discard: turned until it is neither a red three nor wild (a wild one freezes the pile)
    g.pile, g.frozen = {}, false
    while true do
        local c = table.remove(g.stock) :: number
        table.insert(g.pile, c)
        if wild(c) then
            g.frozen = true
        end
        if not (wild(c) or red3(c)) then
            break
        end
    end
    g.step, g.turn, g.closer, g.sum = "draw", (g.dealer + 1) % T.n, -1, {}
    T.phase = "play"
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

local function has_canasta(g: any, t: number): boolean
    for _, m in g.melds[t] do
        if #m >= 7 then
            return true
        end
    end
    return false
end

local function end_hand(T: any, closer: number)
    local g = T.g
    g.closer, g.sum = closer, {}
    for t = 0, 1 do
        local laid, bonus, minus = 0, 0, 0
        for _, m in g.melds[t] do
            for _, c in m do
                laid += points(c)
            end
            if #m >= 7 then
                local _, natural = valid(m, true)
                bonus += if natural then 500 else 300
            end
        end
        local reds = #g.reds[t] * 100 * (if #g.reds[t] == 4 then 2 else 1)
        if g.opened[t] then
            bonus += reds
        else
            minus += reds
        end
        for q = 0, T.n - 1 do
            if side(T, q) == t then
                for _, c in g.hands[q] do
                    minus += points(c)
                end
            end
        end
        if closer >= 0 and side(T, closer) == t then
            bonus += 100
        end
        g.sum[t] = { laid, bonus, minus }
        g.score[t] += laid + bonus - minus
    end
    g.turn, g.step = -1, "over"
    local top = math.max(g.score[0], g.score[1])
    g.winner = if g.score[0] >= g.score[1] then 0 else 1
    T.phase = if top >= TARGET then "match" else "hand"
end

-- What laying `melds` (and adding `adds` cards) leaves: may the turn still end?
local function leaves_ok(g: any, T: any, q: number, used: number, canasta_after: boolean, incoming: number?): string?
    local left = #g.hands[q] - used + (incoming or 0)
    local can = canasta_after or has_canasta(g, side(T, q))
    if left == 0 and not can then
        return "Keep a card to discard: going out needs a canasta"
    end
    if left == 1 and not can then
        return "Keep two cards: one alone could only go out, and going out needs a canasta"
    end
    return nil
end

-- Lay these groups as new melds; `extra` already counted toward the opening (the pile's top).
local function lay(T: any, q: number, gs: { { number } }, extra: number, incoming: number?): string?
    local g = T.g
    local t = side(T, q)
    local used, pts, canasta = 0, extra, false
    for _, gr in gs do
        local going = #g.hands[q] - #gr <= 0
        if valid(gr, true) == nil then
            return "Each meld: three or more of a rank, two naturals at least, three wild cards at most"
        end
        local r = valid(gr, true)
        if r == 3 and not going then
            return "Black threes are laid down only when going out"
        end
        for _, c in gr do
            used += 1
            pts += points(c)
        end
        canasta = canasta or #gr >= 7
    end
    for _, gr in gs do
        local r = valid(gr, true)
        for _, m in g.melds[t] do
            if valid(m, true) == r then
                return "Your side has that rank laid down already: add to it"
            end
        end
    end
    if not g.opened[t] and pts < minimum(g.score[t]) then
        return `Your side's first melds must be worth {minimum(g.score[t])}: these make {pts}`
    end
    local why = leaves_ok(g, T, q, used, canasta, incoming)
    if why then
        return why
    end
    for _, gr in gs do
        for _, c in gr do
            L.remove(g.hands[q], c)
        end
        table.insert(g.melds[t], gr)
    end
    g.opened[t] = true
    return nil
end

local function after(T: any, q: number)
    local g = T.g
    if #g.hands[q] == 0 then
        end_hand(T, q)
    end
end

local function draw(T: any, q: number): string?
    local g = T.g
    if g.step ~= "draw" or g.turn ~= q then
        return "Not your draw"
    end
    local c = table.remove(g.stock)
    if c == nil then
        end_hand(T, -1)
        return nil
    end
    table.insert(g.hands[q], c)
    lay_reds(g, T, q)
    g.step = "meld"
    return nil
end

-- Take the discards: the top laid down with `cards` from the hand (as melds),
-- or onto meld i when cards is empty and i given.
local function take(T: any, q: number, cards: { number }, i: number?): string?
    local g = T.g
    if g.step ~= "draw" or g.turn ~= q then
        return "Not your draw"
    end
    local top = g.pile[#g.pile]
    if top == nil then
        return "No discards"
    end
    if wild(top) or black3(top) then
        return "That top card cannot be taken"
    end
    local t = side(T, q)
    local frozen = g.frozen or not g.opened[t]
    if i then
        if frozen then
            return "The discards are frozen: two naturals of its rank from your hand take them"
        end
        local m = g.melds[t][i]
        if m == nil or valid(m, true) ~= L.rank(top) then
            return "That card does not go on that meld"
        end
        table.insert(m, top)
    else
        if not holds(g.hands[q], cards) then
            return "Not your cards"
        end
        local naturals = 0
        for _, c in cards do
            if not wild(c) and L.rank(c) == L.rank(top) then
                naturals += 1
            end
        end
        if naturals < (if frozen then 2 else 1) then
            return if frozen then "The discards are frozen: two naturals of its rank from your hand take them"
                else "Pick cards of the top card's rank to meld it with"
        end
        local all = table.clone(cards)
        table.insert(all, top)
        local gs = groups(all)
        if gs == nil then
            return "Those cards do not make melds"
        end
        table.insert(g.hands[q], top)   -- for lay to take out
        local why = lay(T, q, gs, 0, #g.pile - 1)
        if why then
            table.remove(g.hands[q])
            return why
        end
    end
    table.remove(g.pile)
    for _, c in g.pile do
        table.insert(g.hands[q], c)
    end
    g.pile, g.frozen = {}, false
    g.step = "meld"
    after(T, q)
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
    local gs = groups(cards)
    if gs == nil then
        return "Those cards do not make melds"
    end
    local why = lay(T, q, gs, 0)
    if why then
        return why
    end
    after(T, q)
    return nil
end

local function attach(T: any, q: number, i: number, cards: { number }): string?
    local g = T.g
    if g.step ~= "meld" or g.turn ~= q then
        return "Draw first"
    end
    local t = side(T, q)
    local m = g.melds[t][i]
    if m == nil or not holds(g.hands[q], cards) then
        return "Not your cards"
    end
    local all = table.clone(m)
    for _, c in cards do
        table.insert(all, c)
    end
    if valid(all, true) == nil or valid(all, true) ~= valid(m, true) then
        return "Those cards do not go on that meld"
    end
    local why = leaves_ok(g, T, q, #cards, #all >= 7)
    if why then
        return why
    end
    for _, c in cards do
        L.remove(g.hands[q], c)
        table.insert(m, c)
    end
    after(T, q)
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
    if #g.hands[q] == 1 and not has_canasta(g, side(T, q)) then
        return "Going out needs a canasta: keep a card"
    end
    L.remove(g.hands[q], c)
    table.insert(g.pile, c)
    if wild(c) then
        g.frozen = true
    end
    if #g.hands[q] == 0 then
        end_hand(T, q)
        return nil
    end
    g.turn, g.step = (q + 1) % T.n, "draw"
    return nil
end

function S.act(T: any, q: number, w: { string }): string?
    local a = w[1]
    if a == "draw" then
        return draw(T, q)
    elseif a == "take" then
        return take(T, q, L.uncsv(w[2]), tonumber(w[3] or ""))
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

-- The melds a bot can make: three naturals of a rank, or (opened) two and a wild.
local function plan(h: { number }, open: boolean): { { number } }
    local by: { [number]: { number } } = {}
    local wilds = {}
    for _, c in h do
        if wild(c) then
            table.insert(wilds, c)
        elseif not black3(c) and not red3(c) then
            by[L.rank(c)] = by[L.rank(c)] or {}
            table.insert(by[L.rank(c)], c)
        end
    end
    local out = {}
    for _, gr in by do
        if #gr >= 3 then
            table.insert(out, table.clone(gr))
        elseif #gr == 2 and open and (#wilds >= 2 or #h <= 6) and #wilds > 0 then
            local gg = table.clone(gr)
            table.insert(gg, table.remove(wilds) :: number)
            table.insert(out, gg)
        end
    end
    return out
end

function S.bot(T: any, q: number)
    local g = T.g
    local t = side(T, q)
    local h = g.hands[q]
    if g.step == "draw" then
        local top = g.pile[#g.pile]
        if top and not wild(top) and not black3(top) and #g.pile >= 2 then
            local frozen = g.frozen or not g.opened[t]
            for i, m in g.melds[t] do
                if not frozen and valid(m, true) == L.rank(top) and take(T, q, {}, i) == nil then
                    return
                end
            end
            local same = {}
            for _, c in h do
                if not wild(c) and L.rank(c) == L.rank(top) then
                    table.insert(same, c)
                end
            end
            if #same >= 2 then
                -- the top with a pair of it, and (to open) every other meld the hand holds
                local with = { same[1], same[2] }
                if not g.opened[t] then
                    for _, m in plan(h, true) do
                        if valid(m, true) ~= L.rank(top) then
                            for _, c in m do
                                table.insert(with, c)
                            end
                        end
                    end
                end
                if take(T, q, with) == nil or take(T, q, { same[1], same[2] }) == nil then
                    return
                end
            end
        end
        draw(T, q)
        return
    end
    -- the opening all at once, or meld by meld once open
    -- to open, every meld it can make, wild cards and all
    local ms = plan(h, true)
    if not g.opened[t] then
        if #ms > 0 then
            local all = {}
            for _, m in ms do
                for _, c in m do
                    table.insert(all, c)
                end
            end
            meld(T, q, all)
        end
    else
        for _, m in ms do
            if T.phase == "play" then
                meld(T, q, m)
            end
        end
    end
    if T.phase ~= "play" or g.step ~= "meld" then
        return
    end
    -- add naturals to its melds, and wild ones to a meld five or six long
    if g.opened[t] then
        for _, c in table.clone(h) do
            for i, m in g.melds[t] do
                if T.phase == "play" and table.find(h, c) then
                    if (not wild(c) and valid(m, true) == L.rank(c)) or (wild(c) and #m >= 5 and #m < 7) then
                        attach(T, q, i, { c })
                    end
                end
            end
        end
    end
    if T.phase ~= "play" or g.step ~= "meld" then
        return
    end
    local function keep(c: number): number
        if wild(c) then
            return 1000
        end
        if black3(c) then
            return -50
        end
        local k = 0
        for _, d in h do
            if d ~= c and not wild(d) and L.rank(d) == L.rank(c) then
                k += 10
            end
        end
        -- a rank the others have laid down lets them take the discards onto it
        for _, m in g.melds[1 - t] do
            if valid(m, true) == L.rank(c) then
                k += 25
            end
        end
        return k - points(c) / 10
    end
    local best, bk = h[1], math.huge
    for _, c in h do
        if keep(c) < bk then
            best, bk = c, keep(c)
        end
    end
    if discard(T, q, best) ~= nil then
        for _, c in table.clone(h) do
            if discard(T, q, c) == nil then
                return
            end
        end
        -- one card and no canasta: lay something down instead is not possible: the hand ends
        end_hand(T, -1)
    end
end

function S.check(T: any): string?
    local g = T.g
    local n = #g.stock + #g.pile
    for q = 0, T.n - 1 do
        n += #g.hands[q]
    end
    for t = 0, 1 do
        n += #g.reds[t]
        for _, m in g.melds[t] do
            n += #m
            if valid(m, true) == nil then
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
    return {
        hand = if me >= 0 then g.hands[me] else nil, counts = counts, melds = g.melds, reds = g.reds,
        pile = g.pile, frozen = g.frozen, stock = #g.stock, opened = g.opened, turn = g.turn, step = g.step,
        score = g.score, sum = g.sum, closer = g.closer, winner = g.winner, dealer = g.dealer,
        side = if me >= 0 then side(T, me) else 0,
        need = if me >= 0 then minimum(g.score[side(T, me)]) else 50,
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

function K.sort(h: { number })
    table.sort(h, function(a: number, b: number): boolean
        local wa, wb = wild(a), wild(b)
        if wa ~= wb then
            return wb
        end
        local ra, rb = L.rank(a), L.rank(b)
        ra = if ra == 1 then 14 else ra
        rb = if rb == 1 then 14 else rb
        return if ra ~= rb then ra < rb else a < b
    end)
end

local SLOT = { { -0.5, 0.18 }, { -0.25, 0.18 }, { 0, 0.18 }, { 0.25, 0.18 }, { 0.5, 0.18 },
               { -0.5, 0.42 }, { -0.25, 0.42 }, { 0, 0.42 }, { 0.25, 0.42 }, { 0.5, 0.42 },
               { -0.5, 0.62 }, { -0.25, 0.62 }, { 0, 0.62 }, { 0.25, 0.62 }, { 0.5, 0.62 } }

local function side_yaw(D: any, v: any, t: number): number
    if D.n == 4 then
        return if t == (v.side or 0) then D.view_yaw else D.view_yaw + math.pi
    end
    return D.yaw(t)
end

function K.draw(D: any, v: any)
    local a = D.view_yaw
    if (v.stock or 0) > 0 then
        for l = 0, math.min(math.ceil(v.stock / 15), 5) - 1 do
            D.lie(0, a, -0.1, -0.02, l, "stock")
        end
    else
        D.place(a, -0.1, -0.02, "stock")
    end
    local pile = v.pile or {}
    if #pile == 0 then
        D.place(a, 0.1, -0.02, "pile")
    end
    for i, c in pile do
        -- a frozen pile has its wild card across
        local across = wild(c) and v.frozen
        D.lie(c, if across then a + math.pi / 2 else a, 0.1 + (i - #pile) * 0.012, -0.02, i,
              if i == #pile then "pile" else nil)
    end
    for t, ms in v.melds or {} do
        local ya = side_yaw(D, v, t)
        for i, m in ms do
            local sl = SLOT[(i - 1) % #SLOT + 1]
            for j, c in m do
                D.lie(c, ya, sl[1] + (j - 1) * 0.006, sl[2] - 0.06 + (j - 1) * 0.03, j, if t == (v.side or -1) then `meld{i}` else nil)
            end
        end
        for j, c in (v.reds or {})[t] or {} do
            D.lie(c, ya + math.pi / 2, 0.7, -0.35 + j * 0.03, j)
        end
    end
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
            return "draw"
        elseif kind == "pile" then
            if #list == 0 then
                D.notice("Pick the cards to meld the top discard with, or click a meld of yours")
                return nil
            end
            return `take {L.csv(list)}`
        elseif kind == "meld" and #list == 0 then
            return `take - {n}`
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
    if D.n == 4 then
        return if D.seat < 0 then `Side {t + 1}` elseif t == (v.side or 0) then "Your side" else "The others"
    end
    return D.who(t)
end

function K.hud(D: any, v: any): (string, string?)
    D.labels(function(q: number): string
        local k = (v.counts or {})[q] or 0
        return if q == v.dealer then `{D.who(q)}: {k} cards, dealer` else `{D.who(q)}: {k} cards`
    end, v.turn)
    D.scores("Canasta: to 5000", { { side_name(D, v, 0), (v.score or {})[0] or 0 }, { side_name(D, v, 1), (v.score or {})[1] or 0 } })
    if v.step == "over" then
        local lines = { if (v.closer or -1) >= 0 then `{D.who(v.closer)} went out` else "The stock ran out: nobody went out" }
        for t = 0, 1 do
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
    local open = (v.opened or {})[v.side or 0]
    if v.step == "draw" then
        if v.frozen or not open then
            return "Draw: the stock, or pick two like the top discard and click it", nil
        end
        return "Draw: the stock, or pick cards to meld the top discard and click it", nil
    end
    local list = D.picked_list()
    if #list == 0 then
        return if open then "Lay down or add to your melds, then discard" else `Your side's first melds must make {v.need or 50}`, nil
    elseif #list == 1 then
        return "One card: click the discards to discard it, or a meld of yours to add it", nil
    end
    local gs = groups(list)
    local pts = 0
    for _, c in list do
        pts += points(c)
    end
    if gs then
        return `{#list} cards, {#gs} meld(s) worth {pts}: click the felt`, nil
    end
    return `{#list} cards: not melds yet`, nil
end

return G
