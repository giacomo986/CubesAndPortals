--!strict
-- The player's half of a dialogue (talk.luau): what is said, written along the
-- bottom of the screen as it is spoken, and the answers to choose from. A left
-- click shows the whole line, another goes on to the next; 1 to 4 choose an answer. Nothing covers the
-- faces, and the player goes on walking and looking about.
local WIDE = 58          -- letters a line of text holds
local SIZE, LINE = 0.034, 0.048
local BOTTOM = 0.79      -- above the bars, as a fraction of the height

-- In the player's language before it is cut in rows and letters; an older client has no core.hud.tr.
-- The number of the bomb is put in words there too (numero.luau).
local N = require("./numero")
local plain = core.hud.tr or function(text: string): string return text end
local function tr(text: string): string return N.line(text, plain) end
local name, colour = "", { 255, 255, 255 }
local lines: { string } = {}
local letters, said, at = 0, 1.0, 0.0   -- in all; seconds to say them; seconds gone
local answers: { string } = {}
local open = false
local busy = false       -- from the first line to the last, the silences between them too: a click breaks nothing
-- One hears what is said to somebody else (their name; "" when it is said to oneself): the clicks stay one's own, and
-- the answers are theirs, until they have taken so long that anybody's will do.
local whose, free = "", false
local took, took_new = "", false          -- what they answered, over the line that comes of it

local function wrap(text: string): { string }
    local out: { string }, line = {}, ""
    for word in string.gmatch(text, "%S+") do
        if line ~= "" and (utf8.len(line) or 0) + 1 + (utf8.len(word) or 0) > WIDE then
            table.insert(out, line)
            line = word
        else
            line = if line ~= "" then line .. " " .. word else word
        end
    end
    if line ~= "" then table.insert(out, line) end
    return out
end

-- The first n letters, not bytes: an accent is two.
local function first(text: string, n: number): string
    if n >= (utf8.len(text) or 0) then return text end
    return string.sub(text, 1, (utf8.offset(text, n + 1) or 1) - 1)
end

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text, "\t")
    if w[1] == "hear" then
        whose = w[2] or ""
    elseif w[1] == "free" then
        free = true
    elseif w[1] == "took" then
        took, took_new = w[2] .. ": " .. tr(w[3]), true
    elseif w[1] == "say" then
        if took_new then took_new = false else took = "" end
        busy = true
        name, answers, open, at = tr(w[2]), {}, true, 0
        local c = string.split(w[3], ",")
        colour = { tonumber(c[1]) or 255, tonumber(c[2]) or 255, tonumber(c[3]) or 255 }
        said = (tonumber(w[4]) or 20) / 20
        lines = wrap(tr(w[5]))
        letters = 0
        for _, l in lines do letters += utf8.len(l) or 0 end
    elseif w[1] == "ask" then
        answers, open = {}, true
        for i = 2, #w do table.insert(answers, tr(w[i])) end
        free, took = false, ""
        lines = {}   -- read already: with both, the box would reach the faces
    elseif w[1] == "hush" or w[1] == "end" then
        open, answers, lines = false, {}, {}
        if w[1] == "end" then whose, took, took_new, busy = "", "", false, false end
    end
end)

core.event.on("core:tick", function(ev) at += ev.dt end)

-- Before a world's own clicks (the kart's, the portal gun's), which would keep them for themselves.
core.event.on("core:input", -20, function(ev)
    if busy and whose == "" and ev.action == "mouse_left" then ev.cancel = true end
    if not open or whose ~= "" and not (free and #answers > 0) then return end
    if #answers > 0 then
        local n = tonumber(string.match(ev.action, "^key_([1-4])$") or "")
        if n and answers[n] then
            ev.cancel = true   -- not the hotbar's
            answers = {}
            core.net.send(0, `pick {n}`)
        end
    elseif ev.action == "mouse_left" then
        ev.cancel = true
        if at < said then at = said else core.net.send(0, "next") end
    end
end)

-- Drawn under a name of the mod's own: a pass's name is one for every world the
-- player has open at once, and with a shared one the second mod to ask for it (the
-- sandbox's incontro, the other of these two worlds) did not load at all.
return function(pass: string) core.hud.pass(pass, 200, function()
    if not open then return end
    local wide = 1.3 / math.max(core.hud.aspect(), 0.1)   -- the box's, as a fraction of the screen's width
    -- The answers alone, or who speaks and the lines.
    local others = #answers > 0 and whose ~= ""
    local rows = if #answers > 0 then #answers + (if others then 1 else 0) else #lines + (if took ~= "" then 2 else 1)
    local high = LINE * rows + 0.03
    local foot = if core.hud.above then core.hud.above(BOTTOM) else BOTTOM   -- over however many bars there are
    core.hud.rect(0.5, foot - high / 2, 1.3, high, 12, 14, 20, 205)
    local left = 0.5 - wide / 2 + 0.03 / math.max(core.hud.aspect(), 0.1)
    local y = foot - high + 0.015 + LINE / 2
    if others then
        core.hud.text(left, y, if free then tr("Puoi rispondere anche tu") else tr("Sceglie") .. " " .. whose, SIZE * 0.85, 0, 170, 176, 190, 255)
        y += LINE
    elseif #answers == 0 and took ~= "" then
        core.hud.text(left, y, first(took, WIDE + 8), SIZE * 0.85, 0, 200, 190, 150, 255)
        y += LINE
    end
    local mine = not others or free
    for i, a in answers do
        core.hud.text(left, y, if mine then `[{i}]  {a}` else `-  {a}`, SIZE, 0, if mine then 255 else 190, if mine then 214 else 180, if mine then 110 else 150, 255)
        y += LINE
    end
    if #answers > 0 then return end
    core.hud.text(left, y, name, SIZE, 0, colour[1], colour[2], colour[3], 255)
    local n = if at >= said then letters else math.floor(letters * at / said)
    for _, l in lines do
        y += LINE
        core.hud.text(left, y, first(l, n), SIZE, 0, 240, 240, 240, 255)
        n = math.max(0, n - (utf8.len(l) or 0))
    end
end) end
