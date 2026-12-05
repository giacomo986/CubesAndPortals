--!strict
-- Blackjack against the table, which is the dealer: one to four players,
-- the table plays the empty seats. A shoe of two decks, shuffled again when
-- under 30 cards are left. Everybody starts with 100 chips and bets 5, 10 or
-- 25 in turn; two cards each face up and two to the dealer, one of them down.
-- Hit, stand or double (on the first two cards: the bet doubled, one more
-- card). Over 21 loses. The dealer draws to 17 and stands on every 17. A
-- blackjack (ace and a ten) pays 3 to 2, a win 1 to 1, a tie gives the bet
-- back. No splitting and no insurance. Fifteen hands make a match; the most
-- chips wins.

local L = require("../lib")

local G: any = {
    id = "blackjack",
    title = "Blackjack",
    choices = { { 1, "Blackjack, alone" }, { 2, "Blackjack for two" }, { 3, "Blackjack for three" },
                { 4, "Blackjack for four" } },
    rules = {
        "Blackjack: how to play",
        "You play against the dealer, the table. Everybody starts with 100 chips.",
        "Bet 5, 10 or 25; then two cards each, and two to the dealer, one face down.",
        "Cards count their number, figures 10, the ace 1 or 11: get nearer to 21 than the dealer.",
        "Hit: one more card. Stand: keep what you have. Over 21 you lose at once.",
        "Double, on your first two cards: the bet doubled and exactly one more card.",
        "The dealer draws to 17 and stands on any 17.",
        "Ace and a ten-card first is blackjack: paid 3 to 2. A win is paid 1 to 1, a tie is a push.",
        "No splitting, no insurance. After fifteen hands, the most chips wins.",
        "Click the buttons on the right of the screen.",
    },
    server = {},
    client = {},
}

local HANDS = 15
local START = 100

local function value(h: { number }): (number, boolean)
    local total, aces = 0, 0
    for _, c in h do
        local r = L.rank(c)
        if r == 1 then
            aces += 1
            total += 1
        else
            total += math.min(r, 10)
        end
    end
    local soft = false
    if aces > 0 and total + 10 <= 21 then
        total += 10
        soft = true
    end
    return total, soft
end

local function natural(h: { number }): boolean
    return #h == 2 and (value(h)) == 21
end

-- ------------------------------------------------------------------ server

local S = G.server

function S.start(T: any)
    local chips = {}
    for q = 0, T.n - 1 do
        chips[q] = START
    end
    T.g = { chips = chips, hand_no = 0, shoe = {} }
    S.deal(T)
end

local function draw(g: any): number
    if #g.shoe == 0 then   -- run out mid-hand: a new shoe of what is not on the table
        local out = {}
        for _, c in g.dealer do
            out[c] = true
        end
        for _, h in g.hands do
            for _, c in h do
                out[c] = true
            end
        end
        for _, c in L.deck(2, 0) do
            if not out[c] then
                table.insert(g.shoe, c)
            end
        end
        L.shuffle(g.shoe)
    end
    return table.remove(g.shoe) :: number
end

function S.deal(T: any)
    local g = T.g
    g.hand_no += 1
    if #g.shoe < 30 then
        g.shoe = L.deck(2, 0)
        L.shuffle(g.shoe)
    end
    g.step = "bet"
    g.hands, g.bets, g.done, g.result, g.dealer, g.hole = {}, {}, {}, {}, {}, true
    for q = 0, T.n - 1 do
        g.hands[q] = {}
        g.bets[q] = 0
    end
    g.turn = -1
    T.phase = "play"
    S.next_bettor(T, -1)
end

-- The next seat after q still with chips to bet, or the cards when all have bet.
function S.next_bettor(T: any, q: number)
    local g = T.g
    for p = q + 1, T.n - 1 do
        if g.chips[p] > 0 then
            g.turn = p
            return
        end
    end
    -- everybody has bet: the cards
    g.step = "play"
    for _ = 1, 2 do
        for p = 0, T.n - 1 do
            if g.bets[p] > 0 then
                table.insert(g.hands[p], draw(g))
            end
        end
        table.insert(g.dealer, draw(g))
    end
    if natural(g.dealer) then
        g.hole = false
        g.step = "dealer"
        g.turn = -1
        return
    end
    S.next_player(T, -1)
end

function S.next_player(T: any, q: number)
    local g = T.g
    for p = q + 1, T.n - 1 do
        if g.bets[p] > 0 and not natural(g.hands[p]) then
            g.turn = p
            return
        end
    end
    g.turn, g.step, g.hole = -1, "dealer", false
end

local function settle(T: any)
    local g = T.g
    local dv = value(g.dealer)
    local dn = natural(g.dealer)
    for q = 0, T.n - 1 do
        local b = g.bets[q]
        if b > 0 then
            local h = g.hands[q]
            local v = value(h)
            local won: number
            if v > 21 then
                won = -b
            elseif natural(h) and not dn then
                won = b * 3 // 2
            elseif dn and not natural(h) then
                won = -b
            elseif dv > 21 or v > dv then
                won = b
            elseif v == dv then
                won = 0
            else
                won = -b
            end
            g.chips[q] += won
            g.result[q] = won
        end
    end
    g.step = "over"
    local anyone = false
    for q = 0, T.n - 1 do
        anyone = anyone or g.chips[q] > 0
    end
    T.phase = if g.hand_no >= HANDS or not anyone then "match" else "hand"
end

local function bet(T: any, q: number, amount: number): string?
    local g = T.g
    if g.step ~= "bet" or g.turn ~= q then
        return "Not your bet"
    end
    if amount ~= 5 and amount ~= 10 and amount ~= 25 then
        return "Bet 5, 10 or 25"
    end
    g.bets[q] = math.min(amount, g.chips[q])
    S.next_bettor(T, q)
    return nil
end

local function hit(T: any, q: number): string?
    local g = T.g
    if g.step ~= "play" or g.turn ~= q then
        return "Not your turn"
    end
    table.insert(g.hands[q], draw(g))
    if value(g.hands[q]) >= 21 then
        S.next_player(T, q)
    end
    return nil
end

local function stand(T: any, q: number): string?
    local g = T.g
    if g.step ~= "play" or g.turn ~= q then
        return "Not your turn"
    end
    S.next_player(T, q)
    return nil
end

local function double(T: any, q: number): string?
    local g = T.g
    if g.step ~= "play" or g.turn ~= q then
        return "Not your turn"
    end
    if #g.hands[q] ~= 2 then
        return "Double only on your first two cards"
    end
    if g.chips[q] < g.bets[q] * 2 then
        return "Not enough chips to double"
    end
    g.bets[q] *= 2
    table.insert(g.hands[q], draw(g))
    S.next_player(T, q)
    return nil
end

function S.act(T: any, q: number, w: { string }): string?
    local a = w[1]
    if a == "bet" then
        return bet(T, q, tonumber(w[2]) or 0)
    elseif a == "hit" then
        return hit(T, q)
    elseif a == "stand" then
        return stand(T, q)
    elseif a == "double" then
        return double(T, q)
    end
    return nil
end

function S.due(T: any): { number }
    local g = T.g
    return if g.turn >= 0 and (g.step == "bet" or g.step == "play") then { g.turn } else {}
end

-- The dealer's turn, a card at a time.
function S.auto(T: any): boolean
    local g = T.g
    if g.step ~= "dealer" then
        return false
    end
    local live = false
    for q = 0, T.n - 1 do
        live = live or (g.bets[q] > 0 and value(g.hands[q]) <= 21 and not natural(g.hands[q]))
    end
    if live and value(g.dealer) < 17 then
        table.insert(g.dealer, draw(g))
        return true
    end
    settle(T)
    return true
end

function S.bot(T: any, q: number)
    local g = T.g
    if g.step == "bet" then
        bet(T, q, if g.chips[q] >= 60 then 10 else 5)
        return
    end
    local v, soft = value(g.hands[q])
    local up = L.rank(g.dealer[1])
    local upv = if up == 1 then 11 else math.min(up, 10)
    if #g.hands[q] == 2 and (v == 10 or v == 11) and upv < 10 and g.chips[q] >= g.bets[q] * 2 then
        double(T, q)
    elseif soft then
        if v <= 17 then hit(T, q) else stand(T, q) end
    elseif v <= 11 or (v <= 16 and upv >= 7) or (v == 12 and upv <= 3) then
        hit(T, q)
    else
        stand(T, q)
    end
end

function S.check(T: any): string?
    local g = T.g
    local n = #g.shoe + #g.dealer
    for q = 0, T.n - 1 do
        n += #g.hands[q]
    end
    return if n <= 104 then nil else `{n} cards`
end

function S.view(T: any, _me: number): any
    local g = T.g
    local dealer = table.clone(g.dealer)
    if g.hole and #dealer >= 2 then
        dealer[2] = 0
    end
    return {
        hands = g.hands, bets = g.bets, chips = g.chips, dealer = dealer, step = g.step, turn = g.turn,
        result = g.result, hand_no = g.hand_no, shoe = #g.shoe,
    }
end

-- ------------------------------------------------------------------ client

local K = G.client

function K.hand(_v: any): { number }?
    return nil
end

function K.counts(_v: any): { number }?
    return nil
end

local CHIP = { { 25, 40, 120, 60 }, { 10, 40, 70, 180 }, { 5, 200, 40, 40 } }

local function stack(D: any, a: number, u: number, v: number, amount: number)
    local h = 0
    for _, ch in CHIP do
        while amount >= ch[1] and h < 0.12 do
            local x, y, z = D.at(a, u, v)
            core.render.box(x, y + h + 0.003, z, 0.035, 0.006, 0.035, ch[2], ch[3], ch[4], 255)
            h += 0.007
            amount -= ch[1]
        end
    end
end

function K.draw(D: any, v: any)
    local a = D.view_yaw
    local dealer = v.dealer or {}
    for i, c in dealer do
        D.lie(c, a, (i - (#dealer + 1) / 2) * 0.07, -0.1, i)
    end
    for q = 0, D.n - 1 do
        local h = (v.hands or {})[q] or {}
        local qa = D.yaw(q)
        for i, c in h do
            D.lie(c, qa, (i - (#h + 1) / 2) * 0.05, 0.42 - i * 0.012, i)
        end
        local b = (v.bets or {})[q] or 0
        if b > 0 then
            stack(D, qa, -0.22, 0.48, b)
        end
    end
end

function K.click(_D: any, _v: any, _what: string): string?
    return nil
end

function K.button(_D: any, _v: any, id: string): string?
    if id == "b5" or id == "b10" or id == "b25" then
        return `bet {string.sub(id, 2)}`
    end
    return id
end

function K.hud(D: any, v: any): (string, string?)
    local chips, bets = v.chips or {}, v.bets or {}
    D.labels(function(q: number): string
        local h = (v.hands or {})[q] or {}
        if #h > 0 then
            return `{D.who(q)}: bet {bets[q] or 0}, hand {value(h)}`
        elseif (bets[q] or 0) > 0 then
            return `{D.who(q)}: bet {bets[q]}`
        end
        return `{D.who(q)}: {chips[q] or 0} chips`
    end, v.turn)
    D.scores(`Blackjack: hand {v.hand_no or 1} of {HANDS}`, D.each(function(q: number): any
        return chips[q] or 0
    end))
    if v.step == "over" then
        local dv = value(v.dealer or {})
        local lines = { if dv > 21 then `The dealer made {dv}: bust` else `The dealer made {dv}` }
        for q = 0, D.n - 1 do
            local r = (v.result or {})[q]
            if r then
                local now = chips[q] or 0
                table.insert(lines, if r > 0 then `{D.who(q)}: won {r}, now {now} chips`
                    elseif r < 0 then `{D.who(q)}: lost {-r}, now {now} chips`
                    else `{D.who(q)}: push, still {now} chips`)
            end
        end
        if D.s.phase == "match" then
            local best, bq = -1, 0
            for q = 0, D.n - 1 do
                if (chips[q] or 0) > best then
                    best, bq = chips[q] or 0, q
                end
            end
            table.insert(lines, `Match over, winner: {D.who(bq)}`)
        end
        D.summary(lines)
        return "", nil
    end
    if v.turn == D.seat then
        if v.step == "bet" then
            D.button("b5", "Bet 5")
            D.button("b10", "Bet 10")
            D.button("b25", "Bet 25")
            return "Your bet", nil
        end
        local h = (v.hands or {})[D.seat] or {}
        D.button("hit", "Hit")
        D.button("stand", "Stand")
        if #h == 2 and (chips[D.seat] or 0) >= (bets[D.seat] or 0) * 2 then
            D.button("double", "Double")
        end
        return `Your hand makes {value(h)}: hit, stand or double`, nil
    end
    if v.step == "dealer" then
        return "The dealer plays", nil
    end
    return if (v.turn or -1) >= 0 then `Turn: {D.who(v.turn)}` else "", nil
end

return G
