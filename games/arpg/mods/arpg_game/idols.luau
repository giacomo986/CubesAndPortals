--!strict
-- The arpg's idols. Both halves read the list; init.luau hands `use` its server
-- state. A file of its own because the type checker gives up on an init.luau any
-- bigger.

local I = {}
I.barrel = require("./botte")          -- here, since init.luau has no local to spare

-- The idols: a click on one in the pouch puts its creature, or a person of the
-- town, before whoever holds it, and spends it. Nobody drops them: they come
-- from /arpg idols. Pictures icon_idol_<key> (tools/make_statuettes.py).
-- Appended only, as the materials.
I.LIST = {
    { key = "zombie", kind = "arpg_core:zombie", name = "ZOMBIE" },
    { key = "skeleton", kind = "arpg_core:skeleton", name = "SKELETON" },
    { key = "imp", kind = "arpg_core:imp", name = "IMP" },
    { key = "grave_lord", kind = "arpg_core:grave_lord", name = "GRAVE LORD" },
    { key = "ember_wing", kind = "arpg_core:ember_wing", name = "EMBERWING" },
    { key = "butcher", kind = "arpg_core:butcher", name = "BUTCHER" },
    { key = "custode", kind = "arpg_crypt:custode", name = "CUSTODE DELLE TOMBE" },
    { key = "smith", kind = "arpg_core:smith", name = "SMITH", person = "smith" },
    { key = "jeweler", kind = "arpg_core:jeweler", name = "JEWELLER", person = "jeweler" },
    { key = "alchemist", kind = "arpg_core:alchemist", name = "ALCHEMIST", person = "alchemist" },
    { key = "guard", kind = "arpg_core:guard", name = "GATE WARDEN", person = "guard" },
} :: { { key: string, kind: string, name: string, person: string? } }

-- An idol used: what it calls stands up two or three steps off, the way
-- they look first. An enemy is of the zone's level, and not in the town.
function I.use(p: number, s: any, k: number, px: number, py: number, pz: number, SV: any, L: any,
               blow_every: (number) -> number, say: (string) -> ())
    local idol = I.LIST[k]
    if idol == nil or (s.idols[k] or 0) < 1 then
        return
    end
    if idol.person == nil and L.at(px, pz) == 1 then
        SV.msg(p, "NOT IN THE TOWN")
        return
    end
    local lx, _, lz = core.player_look(p)
    local ahead = math.atan2(lz, lx or 1)
    for n = 0, 15 do
        local a = ahead + (n // 2 + n % 2) * (if n % 2 == 0 then 1 else -1) * math.pi / 4
        local far = if n < 8 then 3 else 2
        local x, z = math.floor(px + math.cos(a) * far), math.floor(pz + math.sin(a) * far)
        -- At their feet's height, or a step or two off it: whoever is in a
        -- crowd may be standing on it.
        local y = math.floor(py + 0.5)
        for _, dy in { 0, -1, 1, -2 } do
            if SV.standable(x, y + dy, z) then
                y += dy
                break
            end
        end
        if SV.standable(x, y, z) and (idol.person ~= nil or L.at(x, z) ~= 1) then
            local id = core.spawn_mob(idol.kind, x + 0.5, y, z + 0.5)
            if id == 0 then
                break
            end
            s.idols[k] -= 1
            s.dirty = true
            say(`id {table.concat(s.idols, " ")}`)
            if idol.person then
                SV.npc[id] = { kind = idol.person, name = idol.name, x = x, z = z }
                core.mob_face(id, px, pz)
                for q in SV.players do
                    SV.tell_npcs(q)
                end
            else
                local lvl = L.level_at(x, y, z)
                SV.mobs[id] = SV.new_info(idol.kind, lvl, 0)
                core.mob_blow_every(id, blow_every(lvl))
            end
            return
        end
    end
    SV.msg(p, "NO ROOM HERE")
end

return I
