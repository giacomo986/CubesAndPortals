--!strict
-- The number of Pepe's bomb, said in words in the player's own language. A line
-- goes over the wire with it as "<57>" ("Prova numero <57>!"): the text round it
-- is looked up first ("Prova numero {}!" in assets/lang), then the number, whose
-- words are lines of the same files. The source is mods/miccia/numero.luau;
-- tools/share_models.py copies it into the worlds that have a screen of their own.
local UNITS = { "uno", "due", "tre", "quattro", "cinque", "sei", "sette", "otto", "nove" }
local TENS = { [4] = "quaranta", [5] = "cinquanta", [6] = "sessanta", [7] = "settanta", [8] = "ottanta", [9] = "novanta" }

local N = {}
-- 40 to 199, in Italian: quarantuno, quarantotto, quarantatré; centouno, centotto, centoquaranta.
local TEENS = { "dieci", "undici", "dodici", "tredici", "quattordici", "quindici", "sedici", "diciassette", "diciotto", "diciannove" }
function N.words(n: number): string
    if n == 100 then return "cento" end
    if n > 100 and n < 200 then
        local m = n - 100
        if m == 3 then return "centotré" end
        if m == 8 then return "centotto" end
        if m < 10 then return "cento" .. UNITS[m] end
        if m < 20 then return "cento" .. TEENS[m - 9] end
        if m < 40 then
            local ten, unit = if m < 30 then "venti" else "trenta", m % 10
            if unit == 1 or unit == 8 then ten = string.sub(ten, 1, -2) end
            return "cento" .. ten .. (if unit == 0 then "" elseif unit == 3 then "tré" else UNITS[unit])
        end
        return "cento" .. N.words(m)
    end
    local ten, unit = TENS[n // 10], n % 10
    if ten == nil then return tostring(n) end
    if unit == 0 then return ten end
    if unit == 1 or unit == 8 then ten = string.sub(ten, 1, -2) end
    return ten .. (if unit == 3 then "tré" else UNITS[unit])
end
-- "98.1" is novantotto virgola uno: what is left when a player has heard
-- somebody else's high numbers and still has many of their own to find.
function N.said(number: string, tr: (string) -> string): string
    local whole, rest = string.match(number, "^(%d+)%.?(%d*)$")
    if whole == nil then return number end
    local out = tr(N.words(tonumber(whole) or 0))
    if rest and rest ~= "" then
        out ..= " " .. tr("virgola")
        for digit in string.gmatch(rest, "%d") do out ..= " " .. (if digit == "0" then tr("zero") else tr(UNITS[tonumber(digit) or 1])) end
    end
    return out
end
-- A whole line, as it came: translated, and its numbers in words.
function N.line(text: string, tr: (string) -> string): string
    if string.find(text, "<", 1, true) == nil then return tr(text) end
    local alone = string.match(text, "^<([%d%.]+)>(%p*)$")
    local out = if alone then text else tr(text)
    local first = string.match(out, "^<[%d%.]+>") ~= nil
    out = string.gsub(out, "<([%d%.]+)>", function(n: string) return N.said(n, tr) end)
    return if first then string.upper(string.sub(out, 1, 1)) .. string.sub(out, 2) else out
end
return N
