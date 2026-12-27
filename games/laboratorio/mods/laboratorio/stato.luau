--!strict
-- What the laboratory remembers, for whoever is in this world:
--   chiave:<world>  that lock has been turned     pezzo:<world>  that piece of Dado is on the bench
--   dado            he is on his feet             nastro         the tape has been heard
--   parte           the part of the fight to begin again from (1..4)
--   vinto           l'Ospite is beaten            atto           the last act: "", 1 power, 2 the name heard, 3 the lever thrown
local S = {}
function S.get(key: string): string return core.storage_get(key) end
function S.is(key: string): boolean
    local v = core.storage_get(key)
    return v ~= "" and v ~= "0"
end
function S.set(key: string, value: string) core.storage_set(key, value) end
S.WORLDS = { "pista", "inferno", "arena", "arpg", "chambers", "backrooms", "parkour" }
function S.count(stem: string): number
    local n = 0
    for _, w in S.WORLDS do if S.is(stem .. ":" .. w) then n += 1 end end
    return n
end
-- The three of the last act: a lock's own name, and the item that opens it.
S.NEW = { "cimitero", "wasteland", "faro" }
function S.count_new(): number
    local n = 0
    for _, w in S.NEW do if S.is("chiave:" .. w) then n += 1 end end
    return n
end
return S
