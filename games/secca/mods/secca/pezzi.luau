--!strict
-- The six parts of the Morsalto, each at one of three levels: what she is
-- drawn with (tools/make_morsalto.py: no two parts have a cube in common, so
-- any level goes with any other) and what each level is worth in the fight.
-- The first is the ship as Vela had her. Kept by mods/shipyard, for every
-- world of the server; told to every machine, and the same on both sides: `P.at` is right wherever it is asked.
local P = {}
P.PARTS = { "scafo", "cabina", "prua", "cannoni", "motori", "vele" }
P.TOP = 3
P.at = { scafo = 1, cabina = 1, prua = 1, cannoni = 1, motori = 1, vele = 1 } :: { [string]: number }

-- The hull: this much less of every blow, which is never less than one.
function P.blow(n: number): number return math.max(1, n - (P.at.scafo - 1)) end
-- The guns: seconds to load them; at the last level a chain is hit twice.
function P.reload(): number return ({ 1.15, 1.0, 0.85 })[P.at.cannoni] end
function P.hits(): number return if P.at.cannoni == 3 then 2 else 1 end
-- The sails: how fast she goes. The engines: how soon, and how she turns.
function P.fast(): number return 12.5 + 1.5 * (P.at.vele - 1) end
function P.push(): number return 1 + 0.2 * (P.at.motori - 1) end
-- And how long before she can dash again (Space).
function P.dash(): number return ({ 3.5, 3.0, 2.5 })[P.at.motori] end
-- The skull at her bow, that screams with Vela: seconds of breath.
function P.breath(): number return 7.5 - P.at.prua end
-- The cabin, and who looks out from it: how soon the light has found her.
function P.found(): number return ({ 1, 0.85, 0.7 })[P.at.cabina] end

local function text(): string
    local w = { "pezzi" }
    for _, name in P.PARTS do table.insert(w, tostring(P.at[name])) end
    return table.concat(w, "\t")
end
local function reads(from: string)
    local i = 1
    for w in string.gmatch(from, "%d+") do
        local name = P.PARTS[i]
        if name then P.at[name] = math.clamp(tonumber(w) or 1, 1, P.TOP) end
        i += 1
    end
end

if core.side() == "client" then
    core.event.on("core:net_message", function(ev)
        local s = ev.text :: string
        if string.sub(s, 1, 6) == "pezzi\t" then reads(s) end
    end)
    return P
end

for _, name in P.PARTS do
    for n = 1, P.TOP do core.register_model(`secca:morsalto_{name}_{n}`, `morsalto_{name}_{n}.gltf`) end
end
-- `name`: one of PARTS, or "tutti". False: there is no such part, or level.
function P.set(name: string, n: number): boolean
    if n ~= n // 1 or n < 1 or n > P.TOP or (name ~= "tutti" and P.at[name] == nil) then return false end
    for _, q in P.PARTS do if name == "tutti" or name == q then P.at[q] = n end end
    core.net.send(0, text())
    core.event.emit("shipyard:set", { levels = string.gsub(string.sub(text(), 7), "\t", " ") })
    return true
end
core.event.on("shipyard:levels", function(ev) reads(ev.levels) end)
local tell = 0.0
core.event.on("core:tick", function(ev)
    -- Again and again: whoever comes in late has it too.
    tell -= ev.dt
    if tell > 0 then return end
    tell = 2
    core.net.send(0, text())
end)
return P
