--!strict
-- What every game of the French table shares and that does not draw: the
-- cards, the deck, packing a table into a line and back, long lines in pieces.
--
-- A card is 1..108: (deck * 52) + suit * 13 + rank, suits hearts, diamonds,
-- clubs, spades, rank 1 the ace .. 13 the king; 105..108 the jokers. A game
-- with one deck uses 1..52. Past two decks the third begins at 109, after
-- the jokers (L.card): spider's eight runs of spades are eight decks' spades. The faces are mods/scala's (scala:c<face>, 53 the
-- joker, scala:back).

local L = {}

function L.joker(c: number): boolean
    return c > 104 and c <= 108
end

function L.face(c: number): number
    if c > 108 then
        return (c - 109) % 52 + 1
    end
    return if c > 104 then 53 else (c - 1) % 52 + 1
end

-- The card `face` (1..52) of deck `deck` (0, 1, ...): distinct for every deck.
function L.card(deck: number, face: number): number
    return if deck < 2 then deck * 52 + face else 108 + (deck - 2) * 52 + face
end

function L.suit(c: number): number
    return (L.face(c) - 1) // 13
end

function L.rank(c: number): number
    return (L.face(c) - 1) % 13 + 1
end

function L.red(c: number): boolean
    return L.suit(c) <= 1
end

local SUIT_NAME = { [0] = "hearts", "diamonds", "clubs", "spades" }
local RANK_NAME = { "ace", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "jack", "queen", "king" }
L.SUIT_NAME, L.RANK_NAME = SUIT_NAME, RANK_NAME

function L.name_of(c: number): string
    if L.joker(c) then
        return "joker"
    end
    return `{RANK_NAME[L.rank(c)]} of {SUIT_NAME[L.suit(c)]}`
end

-- decks of 52, and that many jokers after them.
function L.deck(decks: number, jokers: number): { number }
    local d = {}
    for i = 1, decks * 52 do
        table.insert(d, i)
    end
    for j = 1, jokers do
        table.insert(d, 104 + j)
    end
    return d
end

function L.shuffle(d: { number })
    for i = #d, 2, -1 do
        local j = math.random(i)
        d[i], d[j] = d[j], d[i]
    end
end

-- Jokers last, then by suit, then by rank (the ace low, or high with ace_high).
function L.sort(h: { number }, ace_high: boolean?, suits: { number }?)
    local order = suits or { [0] = 0, 1, 2, 3 }
    local function r(c: number): number
        local k = L.rank(c)
        return if ace_high and k == 1 then 14 else k
    end
    table.sort(h, function(a, b)
        if L.joker(a) ~= L.joker(b) then
            return L.joker(b)
        end
        if L.joker(a) then
            return a < b
        end
        if L.suit(a) ~= L.suit(b) then
            return order[L.suit(a)] < order[L.suit(b)]
        end
        return r(a) < r(b) or (r(a) == r(b) and a < b)
    end)
end

function L.remove(list: { number }, c: number): boolean
    local i = table.find(list, c)
    if i then
        table.remove(list, i)
        return true
    end
    return false
end

function L.csv(list: { number }): string
    return if #list == 0 then "-" else table.concat(list, ",")
end

function L.uncsv(s: string?, sep: string?): { number }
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

-- A name as one word with nothing in it the packing reads: names go in lines.
function L.word(s: string): string
    local w = string.gsub(s, "[%s_|~,={}']", "_")
    return if w == "" then "-" else w
end

-- A table (numbers, booleans, strings without , = } and tables of them) as a
-- line and back: what a table is kept as and what a player is told.
function L.enc(v: any): string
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
        table.insert(parts, `{L.enc(k)}={L.enc(x)}`)
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

function L.dec(s: string): any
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

-- One message carries 512 bytes at most (net::kMaxWireModText): a longer
-- text goes in pieces, each but the last begun with "~" (nothing sent begins
-- so, and names lose their "~" in word()).
local PIECE = 500
function L.send(player: number, text: string)
    while #text > PIECE do
        core.net.send(player, "~" .. string.sub(text, 1, PIECE - 1))
        text = string.sub(text, PIECE)
    end
    core.net.send(player, text)
end

local pieces: { [number]: string } = {}
function L.joined(from: number, text: string): string?
    if string.sub(text, 1, 1) == "~" then
        pieces[from] = (pieces[from] or "") .. string.sub(text, 2)
        return nil
    end
    local whole = (pieces[from] or "") .. text
    pieces[from] = nil
    return whole
end

-- The next seat round from s, n seats, skipping those `skip` says.
function L.next_seat(n: number, s: number, skip: ((number) -> boolean)?): number
    for k = 1, n do
        local q = (s + k) % n
        if not (skip and skip(q)) then
            return q
        end
    end
    return s
end

return L
