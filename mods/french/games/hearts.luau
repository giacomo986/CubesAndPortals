--!strict
-- Hearts, for four, one deck of 52. Thirteen cards each; before each hand
-- three cards go to the left, then the right, then across, then none. The
-- two of clubs leads the first trick; follow suit if you can, the highest
-- of the suit led takes it. No hearts and no queen of spades on the first
-- trick (unless that is all a hand holds); hearts are led once broken. Every
-- heart taken costs 1, the queen of spades 13; taking all 26 (shooting the
-- moon) gives 26 to each of the others instead. At 100 the match ends and
-- the fewest wins.

local L = require("../lib")

local G: any = {
    id = "hearts",
    title = "Hearts",
    choices = { { 4, "Hearts for four" } },
    rules = {
        "Hearts: how to play",
        "Four players, thirteen cards each. Before each hand you pass three cards:",
        "to the left, then to the right, then across, then none.",
        "Whoever holds the two of clubs leads it. Follow suit if you can:",
        "the highest card of the suit led takes the trick (the ace is high).",
        "No hearts or queen of spades on the first trick, unless you hold nothing else;",
        "hearts may be led only once a heart has been played.",
        "Each heart taken costs 1 point, the queen of spades 13.",
        "Taking all 26 points shoots the moon: the others get 26 each instead.",
        "At 100 the match is over: the fewest points win.",
        "Click a card to play it; to pass, pick three and click Pass.",
    },
    server = {},
    client = {},
}

local C2, QS = 28, 51            -- the two of clubs, the queen of spades
local HEARTS, SPADES = 0, 3

local function hi(c: number): number   -- the ace high
    local r = L.rank(c)
    return if r == 1 then 14 else r
end

local function points(c: number): number
    return if c == QS then 13 elseif L.suit(c) == HEARTS then 1 else 0
end

local PASS_NAME = { [0] = "to the left", [1] = "to the right", [2] = "across", [3] = "no passing" }

-- ------------------------------------------------------------------ server

local S = G.server

function S.start(T: any)
    T.g = { score = { [0] = 0, 0, 0, 0 }, dealer = math.random(4) - 1, hand_no = -1 }
    S.deal(T)
end

function S.deal(T: any)
    local g = T.g
    g.hand_no += 1
    g.dealer = (g.dealer + 1) % 4
    local d = L.deck(1, 0)
    L.shuffle(d)
    g.hands = { [0] = {}, {}, {}, {} }
    for i, c in d do
        table.insert(g.hands[(i - 1) % 4], c)
    end
    g.dir = g.hand_no % 4
    g.passing = g.dir ~= 3
    g.passed = {}
    g.trick, g.taken, g.tricks, g.broken, g.first = {}, { [0] = 0, 0, 0, 0 }, { [0] = 0, 0, 0, 0 }, false, true
    g.sum, g.moon = {}, -1
    g.turn = -1
    T.phase = "play"
    if not g.passing then
        S.begin(T)
    end
end

function S.begin(T: any)
    local g = T.g
    g.passing = false
    for q = 0, 3 do
        if table.find(g.hands[q], C2) then
            g.turn = q
        end
    end
end

local function target(g: any, q: number): number
    return (q + (if g.dir == 0 then 1 elseif g.dir == 1 then 3 else 2)) % 4
end

local function legal(g: any, q: number): { number }
    local h = g.hands[q]
    local out = {}
    if #g.trick == 0 then
        if g.first then
            return { C2 }
        end
        for _, c in h do
            if L.suit(c) ~= HEARTS or g.broken then
                table.insert(out, c)
            end
        end
        return if #out > 0 then out else table.clone(h)
    end
    local led = L.suit(g.trick[1][2])
    for _, c in h do
        if L.suit(c) == led then
            table.insert(out, c)
        end
    end
    if #out > 0 then
        return out
    end
    if g.first then
        for _, c in h do
            if points(c) == 0 then
                table.insert(out, c)
            end
        end
        if #out > 0 then
            return out
        end
    end
    return table.clone(h)
end

local function pass(T: any, q: number, cards: { number }): string?
    local g = T.g
    if not g.passing or g.passed[q] then
        return "Not now"
    end
    if #cards ~= 3 then
        return "Pick three cards to pass"
    end
    local seen = {}
    for _, c in cards do
        if seen[c] or not table.find(g.hands[q], c) then
            return "Not your cards"
        end
        seen[c] = true
    end
    g.passed[q] = cards
    for _, c in cards do
        L.remove(g.hands[q], c)
    end
    for p = 0, 3 do
        if not g.passed[p] then
            return nil
        end
    end
    for p = 0, 3 do
        for _, c in g.passed[p] do
            table.insert(g.hands[target(g, p)], c)
        end
    end
    g.got = {}
    for p = 0, 3 do
        g.got[target(g, p)] = g.passed[p]
    end
    g.passed = {}
    S.begin(T)
    return nil
end

local function play(T: any, q: number, c: number): string?
    local g = T.g
    if g.passing or g.turn ~= q or #g.trick >= 4 then
        return "Not your turn"
    end
    if not table.find(legal(g, q), c) then
        if not table.find(g.hands[q], c) then
            return "Not your card"
        end
        if #g.trick > 0 then
            return "Follow suit"
        end
        return if g.first then "The two of clubs leads" else "Hearts are not broken yet"
    end
    L.remove(g.hands[q], c)
    table.insert(g.trick, { q, c })
    if L.suit(c) == HEARTS then
        g.broken = true
    end
    if g.got then
        g.got[q] = nil
    end
    g.turn = if #g.trick < 4 then (q + 1) % 4 else -1
    return nil
end

function S.act(T: any, q: number, w: { string }): string?
    if w[1] == "pass" then
        return pass(T, q, L.uncsv(w[2]))
    elseif w[1] == "play" then
        return play(T, q, tonumber(w[2]) or 0)
    end
    return nil
end

function S.due(T: any): { number }
    local g = T.g
    if g.passing then
        local out = {}
        for q = 0, 3 do
            if not g.passed[q] then
                table.insert(out, q)
            end
        end
        return out
    end
    return if g.turn >= 0 then { g.turn } else {}
end

-- A full trick, shown a moment, goes to whoever took it.
function S.auto(T: any): boolean
    local g = T.g
    if #g.trick < 4 then
        return false
    end
    local led = L.suit(g.trick[1][2])
    local best = g.trick[1]
    for _, t in g.trick do
        if L.suit(t[2]) == led and hi(t[2]) > hi(best[2]) then
            best = t
        end
    end
    local w = best[1]
    for _, t in g.trick do
        g.taken[w] += points(t[2])
    end
    g.tricks[w] += 1
    g.last = g.trick
    g.trick, g.first, g.turn = {}, false, w
    if #g.hands[w] == 0 then
        local moon = -1
        for q = 0, 3 do
            if g.taken[q] == 26 then
                moon = q
            end
        end
        g.moon, g.sum = moon, {}
        for q = 0, 3 do
            g.sum[q] = if moon < 0 then g.taken[q] elseif q == moon then 0 else 26
            g.score[q] += g.sum[q]
        end
        g.turn = -1
        local over = false
        for q = 0, 3 do
            over = over or g.score[q] >= 100
        end
        T.phase = if over then "match" else "hand"
    end
    return true
end

-- Every card somewhere: in a hand, on the trick or in a trick taken.
function S.check(T: any): string?
    local g = T.g
    local n = #g.trick
    for q = 0, 3 do
        n += #g.hands[q] + 4 * g.tricks[q] + (if g.passed[q] then 3 else 0)
    end
    return if n == 52 then nil else `{n} cards`
end

function S.bot(T: any, q: number)
    local g = T.g
    local h = g.hands[q]
    if g.passing then
        local c = table.clone(h)
        table.sort(c, function(a, b)
            local function danger(x: number): number
                if x == QS then
                    return 100
                elseif L.suit(x) == SPADES and hi(x) > 12 then
                    return 90 + hi(x)
                elseif L.suit(x) == HEARTS then
                    return 40 + hi(x)
                end
                return hi(x)
            end
            return danger(a) > danger(b)
        end)
        pass(T, q, { c[1], c[2], c[3] })
        return
    end
    local ok = legal(g, q)
    local function lowest(list: { number }): number
        local b = list[1]
        for _, c in list do
            if hi(c) < hi(b) then
                b = c
            end
        end
        return b
    end
    local function highest(list: { number }): number
        local b = list[1]
        for _, c in list do
            if hi(c) > hi(b) or (c == QS) then
                b = c
            end
            if b == QS then
                break
            end
        end
        return b
    end
    local pick: number
    if #g.trick == 0 then
        local safe = {}
        for _, c in ok do
            if L.suit(c) ~= HEARTS and not (L.suit(c) == SPADES and hi(c) >= 12) then
                table.insert(safe, c)
            end
        end
        pick = lowest(if #safe > 0 then safe else ok)
    else
        local led = L.suit(g.trick[1][2])
        local top = 0
        local pts = 0
        for _, t in g.trick do
            if L.suit(t[2]) == led and hi(t[2]) > top then
                top = hi(t[2])
            end
            pts += points(t[2])
        end
        if L.suit(ok[1]) == led then
            local under = {}
            for _, c in ok do
                if hi(c) < top then
                    table.insert(under, c)
                end
            end
            if #under > 0 then
                pick = highest(under)
            elseif #g.trick == 3 and pts == 0 then
                pick = highest(ok)
                if pick == QS and #ok > 1 then
                    local rest = table.clone(ok)
                    L.remove(rest, QS)
                    pick = highest(rest)
                end
            else
                pick = lowest(ok)
            end
        else
            if table.find(ok, QS) then
                pick = QS
            else
                local hearts = {}
                for _, c in ok do
                    if L.suit(c) == HEARTS then
                        table.insert(hearts, c)
                    end
                end
                pick = highest(if #hearts > 0 then hearts else ok)
            end
        end
    end
    play(T, q, pick)
end

function S.view(T: any, me: number): any
    local g = T.g
    local counts = {}
    for q = 0, 3 do
        counts[q] = #g.hands[q]
    end
    local passed = {}
    for q = 0, 3 do
        passed[q] = g.passed[q] ~= nil
    end
    return {
        hand = if me >= 0 then g.hands[me] else nil, counts = counts, trick = g.trick, turn = g.turn,
        passing = g.passing, passed = passed, dir = g.dir, taken = g.taken, tricks = g.tricks,
        score = g.score, sum = g.sum, moon = g.moon, broken = g.broken, dealer = g.dealer,
        got = if me >= 0 and g.got then g.got[me] else nil, last = g.last,
        legal = if me >= 0 and g.turn == me and not g.passing then legal(g, me) else nil,
    }
end

-- ------------------------------------------------------------------ client

local K = G.client

function K.hand(v: any): { number }?
    return v.hand
end

function K.counts(v: any): { number }?
    local out = {}
    for q = 0, 3 do
        out[q + 1] = (v.counts or {})[q] or 0
    end
    return out
end

function K.sort(h: { number })
    L.sort(h, true, { [0] = 3, 1, 2, 0 })   -- hearts last, spades first: the dangerous ends apart
end

function K.draw(D: any, v: any)
    for _, t in v.trick or {} do
        D.lie(t[2], D.yaw(t[1]), 0, 0.2, 1)
    end
    for q = 0, 3 do
        local k = (v.tricks or {})[q] or 0
        for i = 1, math.min(k, 6) do
            D.lie(0, D.yaw(q), 0.42, 0.55, i)
        end
    end
end

function K.pick(D: any, v: any, c: number): string?
    if v.passing then
        if (v.passed or {})[D.seat] then
            return nil
        end
        if D.picked[c] then
            D.picked[c] = nil
        else
            local n = 0
            for _ in D.picked do
                n += 1
            end
            if n < 3 then
                D.picked[c] = true
            end
        end
        return nil
    end
    if v.turn == D.seat then
        return `play {c}`
    end
    return nil
end

function K.click(_D: any, _v: any, _what: string): string?
    return nil
end

function K.button(D: any, v: any, id: string): string?
    if id == "pass" and v.passing then
        return `pass {L.csv(D.picked_list())}`
    end
    return nil
end

function K.hud(D: any, v: any): (string, string?)
    D.labels(function(q: number): string
        local pts = (v.taken or {})[q] or 0
        return if v.passing and (v.passed or {})[q] then `{D.who(q)}: passed` else `{D.who(q)}: {pts} taken`
    end, v.turn)
    D.scores("Hearts: at 100, the fewest wins", D.each(function(q: number): any
        return (v.score or {})[q] or 0
    end))
    if D.s.phase == "hand" or D.s.phase == "match" then
        local lines = {}
        if (v.moon or -1) >= 0 then
            table.insert(lines, `{D.who(v.moon)} shot the moon: 26 to everybody else`)
        end
        for q = 0, 3 do
            table.insert(lines, `{D.who(q)}: +{(v.sum or {})[q] or 0}, now {(v.score or {})[q] or 0}`)
        end
        if D.s.phase == "match" then
            local best, bq = math.huge, 0
            for q = 0, 3 do
                local sc = (v.score or {})[q] or 0
                if sc < best then
                    best, bq = sc, q
                end
            end
            table.insert(lines, `Match over, winner: {D.who(bq)}`)
        end
        D.summary(lines)
        return "", nil
    end
    if v.passing then
        if (v.passed or {})[D.seat] then
            return "Waiting for the others to pass", nil
        end
        local n = #D.picked_list()
        if n == 3 then
            D.button("pass", "Pass")
        end
        return `Pick three cards to pass {PASS_NAME[v.dir or 0]} ({n} of 3)`, nil
    end
    if v.got and #v.got > 0 then
        local names = {}
        for _, c in v.got do
            table.insert(names, L.name_of(c))
        end
        return `You were passed: {table.concat(names, ", ")}`, nil
    end
    if v.turn == D.seat then
        return if #(v.trick or {}) == 0 then "Your lead: click a card" else "Your turn: follow suit if you can", nil
    end
    return if (v.turn or -1) >= 0 then `Turn: {D.who(v.turn)}` else "", nil
end

return G
