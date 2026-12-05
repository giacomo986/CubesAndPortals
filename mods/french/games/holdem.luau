--!strict
-- Texas hold'em, two to six, one deck. 1000 chips each, blinds 10 and 20,
-- the button going round. Two cards each, face down; a round of bets, then
-- three cards in the middle (the flop), a round, one more (the turn), a
-- round, the last (the river), a round, and the best five of seven win.
-- Fold, check, call, raise (at least the last raise, or the big blind), all
-- in; side pots for those all in. Thirty hands make a match, or until one
-- seat holds every chip: the most chips wins.

local L = require("../lib")

local G: any = {
    id = "holdem",
    title = "Texas hold'em",
    choices = { { 2, "Hold'em for two" }, { 3, "Hold'em for three" }, { 4, "Hold'em for four" },
                { 5, "Hold'em for five" }, { 6, "Hold'em for six" } },
    rules = {
        "Texas hold'em: how to play",
        "Everybody starts with 1000 chips; the two after the button put in the blinds, 10 and 20.",
        "Two cards each, face down. A round of bets: fold, check, call, raise or go all in.",
        "Then three cards in the middle for everybody (the flop), a round of bets,",
        "a fourth (the turn), a round, a fifth (the river), a last round.",
        "Who is left shows: the best five of their two cards and the five in the middle win the pot.",
        "From the best: straight flush, four of a kind, full house, flush, straight,",
        "three of a kind, two pairs, a pair, the highest card. The ace is high, or low in A-2-3-4-5.",
        "A raise is at least the last raise, or the big blind. All in, you can win only what you matched.",
        "After thirty hands, or when one player has every chip, the most chips wins.",
        "Click the buttons on the right of the screen.",
    },
    server = {},
    client = {},
}

local START, SMALL, BIG, HANDS = 1000, 10, 20, 30

-- ------------------------------------------------------------------ the hands

local function hi(c: number): number
    local r = L.rank(c)
    return if r == 1 then 14 else r
end

local CATEGORY = { "high card", "a pair", "two pairs", "three of a kind", "a straight", "a flush", "a full house",
                   "four of a kind", "a straight flush" }

-- The best five of these cards, as one number (higher is better), and its kind (1..9).
local function score5(ranks: { number }, cat: number): number
    local v = cat
    for i = 1, 5 do
        v = v * 15 + (ranks[i] or 0)
    end
    return v
end

local function straight_top(present: { [number]: boolean }): number
    for top = 14, 5, -1 do
        local ok = true
        for r = top - 4, top do
            local rr = if r == 1 then 14 else r
            if not present[rr] then
                ok = false
                break
            end
        end
        if ok then
            return top
        end
    end
    if present[14] and present[2] and present[3] and present[4] and present[5] then
        return 5
    end
    return 0
end

local function best(cards: { number }): (number, number)
    local by_suit: { [number]: { number } } = {}
    local count: { [number]: number } = {}
    local present: { [number]: boolean } = {}
    for _, c in cards do
        local s, r = L.suit(c), hi(c)
        by_suit[s] = by_suit[s] or {}
        table.insert(by_suit[s], r)
        count[r] = (count[r] or 0) + 1
        present[r] = true
    end
    -- straight flush, flush
    local flush: { number }? = nil
    for _, rs in by_suit do
        if #rs >= 5 then
            local p = {}
            for _, r in rs do
                p[r] = true
            end
            local t = straight_top(p)
            if t > 0 then
                return score5({ t }, 9), 9
            end
            table.sort(rs, function(a: number, b: number): boolean return a > b end)
            flush = rs
        end
    end
    local groups = {}
    for r, n in count do
        table.insert(groups, { r, n })
    end
    table.sort(groups, function(a: { number }, b: { number }): boolean
        return if a[2] ~= b[2] then a[2] > b[2] else a[1] > b[1]
    end)
    local function kickers(skip: { [number]: boolean }, k: number): { number }
        local out = {}
        for r = 14, 2, -1 do
            if present[r] and not skip[r] and #out < k then
                table.insert(out, r)
            end
        end
        return out
    end
    local g1, g2 = groups[1], groups[2]
    if g1[2] == 4 then
        local k = kickers({ [g1[1]] = true }, 1)
        return score5({ g1[1], k[1] }, 8), 8
    end
    if g1[2] == 3 and g2 and g2[2] >= 2 then
        return score5({ g1[1], g2[1] }, 7), 7
    end
    if flush then
        return score5(flush, 6), 6
    end
    local t = straight_top(present)
    if t > 0 then
        return score5({ t }, 5), 5
    end
    if g1[2] == 3 then
        local k = kickers({ [g1[1]] = true }, 2)
        return score5({ g1[1], k[1], k[2] }, 4), 4
    end
    if g1[2] == 2 and g2 and g2[2] == 2 then
        local k = kickers({ [g1[1]] = true, [g2[1]] = true }, 1)
        return score5({ g1[1], g2[1], k[1] }, 3), 3
    end
    if g1[2] == 2 then
        local k = kickers({ [g1[1]] = true }, 3)
        return score5({ g1[1], k[1], k[2], k[3] }, 2), 2
    end
    return score5(kickers({}, 5), 1), 1
end
G.best = best

-- ------------------------------------------------------------------ server

local S = G.server

function S.start(T: any)
    local chips = {}
    for q = 0, T.n - 1 do
        chips[q] = START
    end
    T.g = { chips = chips, button = math.random(T.n) - 1, hand_no = 0 }
    S.deal(T)
end

local function in_hand(g: any, q: number): boolean
    return g.cards[q] ~= nil and not g.folded[q]
end

local function can_act(g: any, q: number): boolean
    return in_hand(g, q) and not g.allin[q]
end

local function next_with_chips(T: any, q: number): number
    local g = T.g
    return L.next_seat(T.n, q, function(p: number): boolean
        return g.chips[p] <= 0 and (g.contrib == nil or (g.contrib[p] or 0) <= 0)
    end)
end

local function put(g: any, q: number, amount: number)
    local a = math.min(amount, g.chips[q])
    g.chips[q] -= a
    g.bet[q] += a
    g.contrib[q] += a
    if g.chips[q] == 0 then
        g.allin[q] = true
    end
end

function S.deal(T: any)
    local g = T.g
    g.hand_no += 1
    local d = L.deck(1, 0)
    L.shuffle(d)
    g.deck, g.board, g.cards = d, {}, {}
    g.folded, g.allin, g.bet, g.contrib, g.acted = {}, {}, {}, {}, {}
    g.result, g.show = {}, {}
    for q = 0, T.n - 1 do
        g.bet[q], g.contrib[q] = 0, 0
        if g.chips[q] > 0 then
            g.cards[q] = { table.remove(d) :: number, table.remove(d) :: number }
        end
    end
    g.button = next_with_chips(T, g.button)
    local players = 0
    for q = 0, T.n - 1 do
        players += if g.cards[q] then 1 else 0
    end
    local sb, bb
    if players == 2 then
        sb = g.button
        bb = next_with_chips(T, sb)
    else
        sb = next_with_chips(T, g.button)
        bb = next_with_chips(T, sb)
    end
    put(g, sb, SMALL)
    put(g, bb, BIG)
    g.street, g.high, g.min_raise = 0, BIG, BIG
    g.turn = -1
    T.phase = "play"
    S.advance(T, bb)
end

-- Whose turn after q, or the next street when the round is over.
function S.advance(T: any, q: number)
    local g = T.g
    local live, acting = 0, 0
    for p = 0, T.n - 1 do
        if in_hand(g, p) then
            live += 1
            if can_act(g, p) then
                acting += 1
            end
        end
    end
    if live <= 1 then
        S.showdown(T)
        return
    end
    -- the next one who still has to act: not matched the bet, or not acted since the last raise
    local p = q
    for _ = 1, T.n do
        p = (p + 1) % T.n
        if can_act(g, p) and (not g.acted[p] or g.bet[p] < g.high) then
            if not (acting == 1 and g.bet[p] >= g.high) then
                g.turn = p
                return
            end
        end
    end
    -- the round is over
    for p2 = 0, T.n - 1 do
        g.bet[p2], g.acted[p2] = 0, false
    end
    g.high, g.min_raise = 0, BIG
    g.street += 1
    if g.street == 1 then
        for _ = 1, 3 do
            table.insert(g.board, table.remove(g.deck) :: number)
        end
    elseif g.street <= 3 then
        table.insert(g.board, table.remove(g.deck) :: number)
    else
        S.showdown(T)
        return
    end
    g.turn = -1
    if acting >= 2 then
        S.advance(T, g.button)
    else
        g.turn = -1   -- everybody all in: the rest of the board, a card at a time (auto)
    end
end

function S.showdown(T: any)
    local g = T.g
    while #g.board < 5 and (function()
        local live = 0
        for p = 0, T.n - 1 do
            live += if in_hand(g, p) then 1 else 0
        end
        return live > 1
    end)() do
        table.insert(g.board, table.remove(g.deck) :: number)
    end
    local live = {}
    for p = 0, T.n - 1 do
        if in_hand(g, p) then
            table.insert(live, p)
        end
    end
    local scores = {}
    if #live > 1 then
        for _, p in live do
            local all = table.clone(g.board)
            table.insert(all, g.cards[p][1])
            table.insert(all, g.cards[p][2])
            local sc, cat = best(all)
            scores[p] = sc
            g.show[p] = cat
        end
    end
    -- the pots, level by level of what each put in
    local levels = {}
    for p = 0, T.n - 1 do
        if g.contrib[p] > 0 and in_hand(g, p) then
            levels[g.contrib[p]] = true
        end
    end
    local sorted = {}
    for lv in levels do
        table.insert(sorted, lv)
    end
    table.sort(sorted)
    local won: { [number]: number } = {}
    local prev = 0
    for _, lv in sorted do
        local pot = 0
        for p = 0, T.n - 1 do
            pot += math.max(0, math.min(g.contrib[p], lv) - prev)
        end
        local winners, top = {}, -1
        for _, p in live do
            if g.contrib[p] >= lv then
                local sc = scores[p] or 0
                if sc > top then
                    winners, top = { p }, sc
                elseif sc == top then
                    table.insert(winners, p)
                end
            end
        end
        local share = pot // #winners
        for i, p in winners do
            won[p] = (won[p] or 0) + share + (if i == 1 then pot - share * #winners else 0)
        end
        prev = lv
    end
    -- what was put in above the highest live level (folded money) goes to the last pot's winners
    local rest = 0
    for p = 0, T.n - 1 do
        rest += math.max(0, g.contrib[p] - prev)
    end
    if rest > 0 then
        local top, tw = -1, live[1]
        for _, p in live do
            if (scores[p] or 0) > top then
                top, tw = scores[p] or 0, p
            end
        end
        won[tw] = (won[tw] or 0) + rest
    end
    for p, w in won do
        g.chips[p] += w
    end
    g.result = won
    g.turn, g.street = -1, 4
    local with = 0
    for p = 0, T.n - 1 do
        with += if g.chips[p] > 0 then 1 else 0
    end
    T.phase = if with <= 1 or g.hand_no >= HANDS then "match" else "hand"
end

local function act(T: any, q: number, what: string, amount: number?): string?
    local g = T.g
    if g.turn ~= q or not can_act(g, q) then
        return "Not your turn"
    end
    local owe = g.high - g.bet[q]
    if what == "fold" then
        g.folded[q] = true
    elseif what == "check" then
        if owe > 0 then
            return "You cannot check: call, raise or fold"
        end
    elseif what == "call" then
        put(g, q, owe)
    elseif what == "raise" or what == "allin" then
        local to = if what == "allin" then g.bet[q] + g.chips[q] else (amount or 0)
        local by = to - g.high
        if to > g.bet[q] + g.chips[q] then
            return "Not enough chips"
        end
        if what == "raise" and by < g.min_raise then
            return `Raise to {g.high + g.min_raise} at least`
        end
        put(g, q, to - g.bet[q])
        if g.bet[q] > g.high then
            if g.bet[q] - g.high >= g.min_raise then
                g.min_raise = g.bet[q] - g.high
                for p = 0, T.n - 1 do
                    g.acted[p] = false
                end
            end
            g.high = g.bet[q]
        end
    else
        return nil
    end
    g.acted[q] = true
    S.advance(T, q)
    return nil
end

function S.act(T: any, q: number, w: { string }): string?
    return act(T, q, w[1] or "", tonumber(w[2] or ""))
end

function S.due(T: any): { number }
    local g = T.g
    return if g.turn >= 0 then { g.turn } else {}
end

-- Everybody all in: the board comes a card at a time.
function S.auto(T: any): boolean
    local g = T.g
    if g.turn >= 0 or T.phase ~= "play" then
        return false
    end
    if #g.board < 5 then
        table.insert(g.board, table.remove(g.deck) :: number)
        g.street = if #g.board == 3 then 1 elseif #g.board == 4 then 2 else 3
        return true
    end
    S.showdown(T)
    return true
end

-- How often these two cards win against `opps` hands at random, with the
-- board as it is and the rest of it dealt at random (ties shared): `sims` deals.
local function equity(hole: { number }, board: { number }, opps: number, sims: number): number
    local known = {}
    for _, c in hole do
        known[c] = true
    end
    for _, c in board do
        known[c] = true
    end
    local rest = {}
    for c = 1, 52 do
        if not known[c] then
            table.insert(rest, c)
        end
    end
    local need = 2 * opps + (5 - #board)
    local won = 0
    for _ = 1, sims do
        for i = 1, need do   -- a partial shuffle: the first `need` at random
            local j = math.random(i, #rest)
            rest[i], rest[j] = rest[j], rest[i]
        end
        local full = table.clone(board)
        for i = 2 * opps + 1, need do
            table.insert(full, rest[i])
        end
        local mine = table.clone(full)
        table.insert(mine, hole[1])
        table.insert(mine, hole[2])
        local me = best(mine)
        local beaten, ties = false, 0
        for o = 0, opps - 1 do
            local theirs = table.clone(full)
            table.insert(theirs, rest[2 * o + 1])
            table.insert(theirs, rest[2 * o + 2])
            local v = best(theirs)
            if v > me then
                beaten = true
                break
            elseif v == me then
                ties += 1
            end
        end
        if not beaten then
            won += 1 / (ties + 1)
        end
    end
    return won / sims
end
G.equity = equity

-- The table plays by its chances: what share of the pot its cards are worth
-- against the hands still in (a hundred deals at random), against what a
-- call costs, with now and then a bet on nothing.
function S.bot(T: any, q: number)
    local g = T.g
    local owe = g.high - g.bet[q]
    local opps = 0
    local pot = 0
    for p = 0, T.n - 1 do
        if p ~= q and in_hand(g, p) then
            opps += 1
        end
        pot += g.contrib[p]
    end
    local eq = equity(g.cards[q], g.board, math.max(opps, 1), 100)
    local fair = 1 / (math.max(opps, 1) + 1)   -- a share as good as anybody's
    local most = g.bet[q] + g.chips[q]
    local function raise(frac: number)
        local to = math.min(g.high + math.max(g.min_raise, math.floor(pot * frac)), most)
        if to >= most then
            act(T, q, "allin")
        elseif to - g.high >= g.min_raise then
            act(T, q, "raise", to)
        elseif owe > 0 then
            act(T, q, "call")
        else
            act(T, q, "check")
        end
    end
    local odds = owe / math.max(pot + owe, 1)
    if eq > fair + 0.35 and g.chips[q] > owe then
        raise(1.0)
    elseif eq > fair + 0.15 and g.chips[q] > owe and math.random() < 0.6 then
        raise(0.5)
    elseif owe == 0 then
        if math.random() < 0.06 and g.chips[q] > BIG * 4 then
            raise(0.5)   -- a bluff
        else
            act(T, q, "check")
        end
    elseif eq > odds + 0.03 then
        act(T, q, "call")
    else
        act(T, q, "fold")
    end
end

function S.check(T: any): string?
    local g = T.g
    local total = 0
    for q = 0, T.n - 1 do
        total += g.chips[q] + (if T.phase == "play" then g.contrib[q] else 0)
    end
    if total ~= START * T.n then
        return `{total} chips`
    end
    local n = #g.deck + #g.board
    for _, c in g.cards do
        n += #c
    end
    return if n == 52 then nil else `{n} cards`
end

function S.view(T: any, me: number): any
    local g = T.g
    local cards = {}
    for q, c in g.cards do
        if q == me or (g.street >= 4 and g.show[q] ~= nil) then
            cards[q] = c
        end
    end
    local counts = {}
    for q = 0, T.n - 1 do
        counts[q] = if in_hand(g, q) then 2 else 0
    end
    local pot = 0
    for q = 0, T.n - 1 do
        pot += g.contrib[q]
    end
    return {
        hand = if me >= 0 and g.cards[me] then g.cards[me] else nil, cards = cards, counts = counts,
        board = g.board, chips = g.chips, bet = g.bet, folded = g.folded, allin = g.allin, pot = pot,
        turn = g.turn, button = g.button, street = g.street, high = g.high, min_raise = g.min_raise,
        result = g.result, show = g.show, hand_no = g.hand_no,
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
        out[q + 1] = if v.street >= 4 and (v.cards or {})[q] then 0 else k
    end
    return out
end

function K.sort(h: { number })
    table.sort(h, function(a, b) return hi(a) > hi(b) end)
end

local CHIP = { { 100, 30, 30, 30 }, { 25, 40, 140, 60 }, { 10, 40, 70, 180 }, { 5, 200, 40, 40 }, { 1, 230, 230, 230 } }

local function stack(D: any, a: number, u: number, v: number, amount: number)
    local x, y, z = D.at(a, u, v)
    local h = 0
    for _, ch in CHIP do
        local n = 0
        while amount >= ch[1] and n < 12 do
            core.render.box(x, y + h + 0.003, z, 0.035, 0.006, 0.035, ch[2], ch[3], ch[4], 255)
            h += 0.007
            amount -= ch[1]
            n += 1
        end
    end
end

function K.draw(D: any, v: any)
    local a = D.view_yaw
    local board = v.board or {}
    for i, c in board do
        D.lie(c, a, (i - 3) * 0.12, -0.05, 1)
    end
    for i = #board + 1, 5 do
        D.place(a, (i - 3) * 0.12, -0.05, "board")
    end
    stack(D, a, 0, -0.27, v.pot or 0)
    for q = 0, D.n - 1 do
        local qa = D.yaw(q)
        local b = (v.bet or {})[q] or 0
        if b > 0 then
            stack(D, qa, 0.18, 0.45, b)
        end
        local shown = (v.cards or {})[q]
        if shown and (v.street or 0) >= 4 and q ~= D.seat then
            D.lie(shown[1], qa, -0.06, 0.55, 1)
            D.lie(shown[2], qa, 0.06, 0.55, 1)
        end
        if q == v.button then
            local x, y, z = D.at(qa, -0.25, 0.5)
            core.render.box(x, y + 0.006, z, 0.05, 0.012, 0.05, 240, 240, 240, 255)
        end
    end
end

function K.click(_D: any, _v: any, _what: string): string?
    return nil
end

local function pot_bet(v: any, seat: number): number
    return math.min(math.max(v.pot or 0, BIG), ((v.chips or {})[seat] or 0) + ((v.bet or {})[seat] or 0))
end

local function raise_to(v: any, seat: number, times: number): number
    local mine = (v.bet or {})[seat] or 0
    local most = mine + ((v.chips or {})[seat] or 0)
    return math.min(math.max((v.high or 0) + (v.min_raise or BIG), (v.high or 0) * times), most)
end

function K.button(D: any, v: any, id: string): string?
    if id == "raise" then
        return `raise {raise_to(v, D.seat, 1)}`
    elseif id == "raise3" then
        return `raise {raise_to(v, D.seat, 3)}`
    elseif id == "pot" then
        return `raise {pot_bet(v, D.seat)}`
    end
    return id
end

local STREET = { [0] = "Before the flop", "The flop", "The turn", "The river", "The showdown" }

function K.hud(D: any, v: any): (string, string?)
    local chips, bet = v.chips or {}, v.bet or {}
    D.labels(function(q: number): string
        if (v.folded or {})[q] then
            return `{D.who(q)}: folded`
        elseif (v.allin or {})[q] then
            return `{D.who(q)}: all in`
        elseif (bet[q] or 0) > 0 then
            return `{D.who(q)}: {chips[q] or 0} chips, bet {bet[q]}`
        end
        return `{D.who(q)}: {chips[q] or 0} chips`
    end, v.turn)
    D.scores(`Hold'em: hand {v.hand_no or 1} of {HANDS}, pot {v.pot or 0}`, D.each(function(q: number): any
        return chips[q] or 0
    end))
    if (v.street or 0) >= 4 then
        local lines = {}
        for q, w in v.result or {} do
            local kind = (v.show or {})[q]
            if q == D.seat then
                table.insert(lines, if kind then `You win {w} with {CATEGORY[kind]}` else `You win {w}`)
            else
                table.insert(lines, if kind then `{D.who(q)} wins {w} with {CATEGORY[kind]}` else `{D.who(q)} wins {w}`)
            end
        end
        if D.s.phase == "match" then
            local top, tq = -1, 0
            for q = 0, D.n - 1 do
                if (chips[q] or 0) > top then
                    top, tq = chips[q] or 0, q
                end
            end
            table.insert(lines, `Match over, winner: {D.who(tq)}`)
        end
        D.summary(lines)
        return "", nil
    end
    if v.turn == D.seat then
        local owe = (v.high or 0) - (bet[D.seat] or 0)
        local mine = chips[D.seat] or 0
        D.button("fold", "Fold")
        D.button(if owe > 0 then "call" else "check", if owe > 0 then `Call {math.min(owe, mine)}` else "Check")
        local r1 = raise_to(v, D.seat, 1)
        if mine > owe and r1 - (v.high or 0) >= (v.min_raise or BIG) then
            if (v.high or 0) == 0 then
                D.button("raise", `Bet {r1}`)
                local pb = pot_bet(v, D.seat)
                if pb > r1 then
                    D.button("pot", `Bet the pot ({pb})`)
                end
            else
                D.button("raise", `Raise to {r1}`)
                local r3 = raise_to(v, D.seat, 3)
                if r3 > r1 then
                    D.button("raise3", `Raise to {r3}`)
                end
            end
        end
        if mine > 0 then
            D.button("allin", `All in ({mine})`)
        end
        return `{STREET[v.street or 0]}: your turn`, nil
    end
    return if (v.turn or -1) >= 0 then `{STREET[v.street or 0]}: {D.who(v.turn)} to act` else STREET[v.street or 0], nil
end

return G
