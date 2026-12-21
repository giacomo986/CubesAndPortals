--!strict
-- borgo: Borgo Campana rebuilt by its mayor (docs/SPOSI_E_ORCO.it.md, section 4).
--
-- One village a world is Borgo Campana, in ruins (mods/villages): l'Orco Tarantolone danced it flat (mods/ogre).
-- Whoever deals him the last blow becomes its MAYOR; whoever fought him with them sits on its COUNCIL. The notice
-- board on the square (right click) shows the borgo: its level, its building sites, its taxes, its ordinances.
--
--   Building sites  every ruined building is one, the well and the lamps too. The mayor opens up to OPEN of them
--                   at a time; the mayor and the council bring what each asks for (from their bag, at the board).
--                   Once it has all it asked for it is built whole again where it stands (villages:rebuild): at
--                   once if the ogre was forgiven -- he carries the beams -- or else at the next dawn. A rebuilt
--                   house has its bed again, and a family comes back to it (mods/villagers finds homes by them).
--                   The hall asks for the bell the ogre gave back (ogre:campana): it hangs in it again.
--   Levels          Rovine, then Borgo (a quarter rebuilt and the well), Paese (more than half and the hall),
--                   Citta' (all of it). Each level past Rovine opens a slot for an ordinance.
--   Taxes           every dawn a ruby for every rebuilt house, more at a higher level; the mayor collects them.
--   Ordinances      the mayor's laws, one a slot: the Saturday market (taxes half again), lanterns in the square
--                   (the lamps lit, free), the patron's feast (every seventh dawn the taxes three times over, and
--                   the ogre, if forgiven, leads it), the light tax (taxes halved, every site asks a quarter less).
--
-- The mayor may hand the sash to somebody on the council who is here. Everything is kept in the mod's storage by
-- player key, so it outlives the session; the sites are told again by mods/villages every session.

local BOARD = core.register_node("borgo:board", 120, 84, 48, true, 0, "facedir", 0, 1.0, "wood")
core.node_box(BOARD, 0.1, 0.0, 0.4, 0.9, 1.0, 0.6)
core.page_register("borgo", "Borgo Campana")
core.command("borgo", "[sindaco|problema <kind>|via] -- Borgo Campana: where it is, who its mayor is (admin: tests)")

local OPEN = 2
local LEVELS = { "Rovine", "Borgo", "Paese", "Citta'" }
local LEVEL_TAX = { 0, 1, 2, 3 }
type Law = { key: string, name: string, says: string }
local LAWS: { Law } = {
    { key = "market", name = "Saturday market", says = "taxes half again" },
    { key = "lanterns", name = "Lanterns in the square", says = "the lamps lit, for free" },
    { key = "feast", name = "The patron's feast", says = "every seventh dawn the taxes three times over" },
    { key = "light", name = "Light tax", says = "taxes halved, every site asks a quarter less" },
    { key = "curfew", name = "Curfew", says = "no creature of the night in the borgo, but taxes a quarter less (none with a watch)" },
}

-- What a building site asks for, by kind: item, how many.
local NEEDS: { [string]: { { any } } } = {
    well = { { "rocks:cobblestone", 20 }, { "ore:iron", 2 } },
    lamps = { { "timber:log", 6 }, { "ore:coal", 6 } },
    house = { { "timber:planks", 32 }, { "timber:log", 8 }, { "rocks:cobblestone", 12 }, { "core:glass", 4 } },
    family = { { "timber:planks", 48 }, { "timber:log", 12 }, { "rocks:cobblestone", 16 }, { "core:glass", 6 } },
    tall = { { "timber:planks", 64 }, { "timber:log", 12 }, { "rocks:cobblestone", 20 }, { "core:glass", 8 } },
    smithy = { { "rocks:cobblestone", 40 }, { "timber:planks", 16 }, { "ore:iron", 6 } },
    hall = { { "timber:planks", 48 }, { "rocks:cobblestone", 24 }, { "core:glass", 8 }, { "ogre:campana", 1 } },
    barracks = { { "rocks:cobblestone", 32 }, { "timber:planks", 24 }, { "ore:iron", 4 } },
    farm = { { "timber:log", 8 }, { "core:dirt", 16 } },
    other = { { "timber:planks", 32 }, { "rocks:cobblestone", 24 } },
}
local KIND_NAME: { [string]: string } = {
    well = "The well", lamps = "The lamps", house = "A house", family = "A family house", tall = "A tall house",
    smithy = "The smithy", hall = "The hall", barracks = "The barracks", farm = "A farm",
}
local HOUSES = { house = true, family = true, tall = true }

type Site = { index: number, kind: string, x: number, y: number, z: number, w: number, d: number }
local sites: { [number]: Site } = {}
local order: { number } = {}            -- the sites' indices, the well and the lamps first
local square: { number }? = nil         -- x, y, z of the square's middle

-- ------------------------------------------------------------ what is kept

local function get(key: string): string return core.storage_get(key) end
local function set(key: string, v: string) core.storage_set(key, v) end

local function mayor(): string return get("mayor") end
local function council(): { [string]: string }    -- key -> name
    local out = {}
    for part in string.gmatch(get("council"), "[^;]+") do
        local k, n = string.match(part, "^([^=]+)=(.*)$")
        if k and n then out[k] = n end
    end
    return out
end
local function save_council(c: { [string]: string })
    local parts = {}
    for k, n in c do table.insert(parts, `{k}={n}`) end
    set("council", table.concat(parts, ";"))
end

local function built(i: number): boolean return get(`built {i}`) == "1" end
local function is_open(i: number): boolean return get(`open {i}`) == "1" end
local function law_on(key: string): boolean return string.find(`;{get("laws")};`, `;{key};`, 1, true) ~= nil end

local function got(i: number): { [string]: number }
    local out = {}
    for part in string.gmatch(get(`got {i}`), "[^;]+") do
        local item, n = string.match(part, "^([^=]+)=(%d+)$")
        if item and n then out[item] = tonumber(n) :: number end
    end
    return out
end
local function save_got(i: number, g: { [string]: number })
    local parts = {}
    for item, n in g do table.insert(parts, `{item}={n}`) end
    set(`got {i}`, table.concat(parts, ";"))
end

local function needs(s: Site): { { any } }
    local list = NEEDS[s.kind] or NEEDS.other
    if not law_on("light") then return list end
    local out = {}
    for _, n in list do
        table.insert(out, { n[1], if n[1] == "ogre:campana" then 1 else math.max(1, math.ceil(n[2] * 0.75)) })
    end
    return out
end

local function complete(s: Site): boolean
    local g = got(s.index)
    for _, n in needs(s) do
        if (g[n[1]] or 0) < n[2] then return false end
    end
    return true
end

local function level(): number
    local total, done = 0, 0
    for _, i in order do
        local s = sites[i]
        if s.kind ~= "lamps" and s.kind ~= "well" then
            total += 1
            if built(i) then done += 1 end
        end
    end
    if total == 0 then return 1 end
    local f = done / total
    local hall = true     -- rebuilt, or there is none to rebuild
    for _, i in order do
        if sites[i].kind == "hall" and not built(i) then hall = false end
    end
    if f >= 1 then return 4 end
    if f > 0.5 and hall then return 3 end
    if f >= 0.25 and built(0) then return 2 end
    return 1
end

local function houses_built(): number
    local n = 0
    for _, i in order do
        if HOUSES[sites[i].kind] and built(i) then n += 1 end
    end
    return n
end

-- A rebuilt barracks: the watch keeps the curfew, and it costs no taxes.
local function watch(): boolean
    for _, i in order do
        if sites[i].kind == "barracks" and built(i) then return true end
    end
    return false
end

-- The houses rebuilt less those whose family left for want of trust.
local function lived(): number
    return math.max(0, houses_built() - (tonumber(get("empty")) or 0))
end

-- ------------------------------------------------------------ who is who

local function key_of(p: number): string return core.player_key(p) end
local function is_mayor(p: number): boolean return mayor() ~= "" and key_of(p) == mayor() end
local function on_council(p: number): boolean return is_mayor(p) or council()[key_of(p)] ~= nil end

local function online(key: string): number?
    for _, p in core.players() do
        if key_of(p) == key then return p end
    end
    return nil
end

local function tell_council(text: string)
    local c = council()
    c[mayor()] = "mayor"
    for k in c do
        local p = online(k)
        if p then core.notice(p, text) end
    end
end

-- ------------------------------------------------------------ problems and trust

-- The board's PROBLEMS: short errands that come at dawn, at most two at a time, and are due three dawns later.
-- Solved, the village trusts its mayor more (TRUST 0-100, 50 when the mayor is made); left to go bad, less.
-- Trust is the taxes' share -- half under 30, a quarter more over 75 -- and the families: under 20 one leaves at
-- every dawn (its house stands empty and pays nothing), from 50 up one comes back.
--
--   prowlers  at night three runners come out by the farm (or the square): strike them down.
--   siege     at dusk the dead come at the borgo, six zombies and two skeletons: none left by dawn.
--   well      the well is muddy: eight gravel to filter it (a rebuilt well only).
--   drought   the fields are dry: four buckets of water (a rebuilt farm only).
--   wall      two neighbours quarrel over a wall: eight blocks of cobblestone or bricks laid in the borgo.
--   merchant  a merchant cheats with his weights: three iron for honest ones (from the level Borgo).
--   feast     the ogre wants a feast (forgiven only): six loaves; the feast is that evening.
-- The curfew keeps the prowlers and the sieges away, and every creature of the night out of the borgo (CURFEW_R
-- round its square). A peaceful world has none of them either.
type Problem = { kind: string, due: number, done: number }
type Kind = { says: string, item: string?, want: number, fight: boolean? }
local PROBLEMS: { [string]: Kind } = {
    prowlers = { says = "Prowlers at the farm by night: strike them down.", want = 3, fight = true },
    siege = { says = "A siege is announced for tonight: let none of the dead stand at dawn.", want = 8, fight = true },
    well = { says = "The well is muddy: bring gravel to filter it.", item = "gravel:gravel", want = 8 },
    drought = { says = "The fields are dry: bring buckets of water.", item = "lakes:bucket_water", want = 4 },
    wall = { says = "Two neighbours quarrel over a wall: lay cobblestone or bricks in the borgo.", want = 8 },
    merchant = { says = "A merchant cheats with his weights: bring iron for honest ones.", item = "ore:iron", want = 3 },
    feast = { says = "The ogre wants a feast: bring bread, and it is tonight.", item = "farm:bread", want = 6 },
}
local PROBLEM_ORDER = { "prowlers", "well", "wall", "siege", "drought", "merchant", "feast" }

local function trust(): number return tonumber(get("trust")) or 50 end
local function add_trust(d: number)
    set("trust", tostring(math.clamp(trust() + d, 0, 100)))
end

local function problems(): { Problem }
    local out = {}
    for part in string.gmatch(get("problems"), "[^;]+") do
        local k, due, done = string.match(part, "^(%a+):(%d+):(%d+)$")
        if k and PROBLEMS[k] then
            table.insert(out, { kind = k, due = tonumber(due) :: number, done = tonumber(done) :: number })
        end
    end
    return out
end
local function save_problems(list: { Problem })
    local parts = {}
    for _, pr in list do table.insert(parts, `{pr.kind}:{pr.due}:{pr.done}`) end
    set("problems", table.concat(parts, ";"))
end

-- The creatures a fight problem called, while they live: kind -> ids. Not kept: after a restart they are called
-- again the next night (those of before stay, as any creature of the night).
local called: { [string]: { number } } = {}

local function solved(kind: string)
    local list = problems()
    for i, pr in list do
        if pr.kind == kind then
            table.remove(list, i)
            break
        end
    end
    save_problems(list)
    called[kind] = nil
    add_trust(if kind == "feast" then 15 else 10)
    tell_council(`Borgo Campana: solved -- {PROBLEMS[kind].says}`)
    if kind == "feast" then core.event.emit("borgo:feast", { day = tonumber(get("day")) or 0 }) end
end

local function progress(kind: string, n: number)
    local list = problems()
    for _, pr in list do
        if pr.kind == kind then
            pr.done = math.min(PROBLEMS[kind].want, pr.done + n)
            save_problems(list)
            if pr.done >= PROBLEMS[kind].want then solved(kind) end
            return
        end
    end
end


-- The fight problems at their hour: called once, then counted as they fall.
local function active(kind: string): boolean
    for _, pr in problems() do
        if pr.kind == kind then return true end
    end
    return false
end

-- The creatures a problem calls are made a little sturdier, to MARK: a dead one's id goes to the next creature
-- that comes to be, in the same tick (a runner at the other end of the borgo), and that one has the health it was
-- born with. Crossed out (0) once found not ours. mob_life, not mob_pos, which still finds one dying.
local MARK = 23
local function ours(id: number): boolean
    local life, whole = core.mob_life(id)
    return life ~= nil and whole == MARK
end

local function call(kind: string, tod: number)
    if square == nil then return end
    local sq = square :: { number }
    local night = tod > 0.8 or tod < 0.2
    local dusk = tod > 0.74 or tod < 0.2
    local ids = called[kind]
    if ids == nil then
        if (kind == "prowlers" and not night) or (kind == "siege" and not dusk) then return end
        local cx, cz, r = sq[1], sq[3], 6
        local who = { "mobs:runner", "mobs:runner", "mobs:runner" }
        if kind == "prowlers" then
            for _, i in order do
                if sites[i].kind == "farm" then cx, cz = sites[i].x + sites[i].w // 2, sites[i].z + sites[i].d // 2 end
            end
        else
            -- From one side of the borgo, 30 out.
            local a = math.random() * 2 * math.pi
            cx, cz, r = sq[1] + math.floor(math.cos(a) * 30), sq[3] + math.floor(math.sin(a) * 30), 5
            who = { "mobs:zombie", "mobs:zombie", "mobs:zombie", "mobs:zombie", "mobs:zombie", "mobs:zombie",
                    "mobs:skeleton", "mobs:skeleton" }
        end
        if not core.loaded(cx, sq[2], cz) then return end
        ids = {}
        for n, name in who do
            local x, z = cx + (n % 3 - 1) * r // 2, cz + (n // 3 - 1) * r // 2
            local id = core.spawn_mob(name, x + 0.5, core.terrain_height(x, z), z + 0.5)
            if id ~= 0 then
                core.mob_health(id, MARK)
                table.insert(ids :: { number }, id)
            end
        end
        if #(ids :: { number }) == 0 then return end
        called[kind] = ids
        tell_council(if kind == "siege" then "Borgo Campana: the dead are at the gates!"
            else "Borgo Campana: prowlers at the farm!")
        return
    end
    local alive = 0
    local list = ids :: { number }
    for n, id in list do
        if id ~= 0 and not ours(id) then list[n] = 0 end
        if list[n] ~= 0 then alive += 1 end
    end
    local want = PROBLEMS[kind].want
    local fallen = want - math.min(want, alive)
    for _, pr in problems() do
        if pr.kind == kind and fallen > pr.done then progress(kind, fallen - pr.done) end
    end
end

-- What a problem asks for, out of a player's bag: what the page says after.
local function hand_over(p: number, kind: string): string?
    local k = PROBLEMS[kind]
    if k == nil or k.item == nil then return nil end
    for _, pr in problems() do
        if pr.kind == kind then
            local took = core.take_item(p, k.item :: string, k.want - pr.done)
            if took == 0 then return "You have nothing of what it wants." end
            progress(kind, took)
            return `You hand over {took}.`
        end
    end
    return nil
end

-- A wall laid in the borgo: what the neighbours want.
local CURFEW_R = 40
local NIGHT = { ["mobs:zombie"] = true, ["mobs:skeleton"] = true, ["mobs:runner"] = true }
local WALL = { ["rocks:cobblestone"] = true, ["rocks:mossy_cobblestone"] = true, ["rocks:brick"] = true }
core.event.on("core:placed", function(ev)
    if square == nil or not WALL[core.node_name(ev.id :: number)] then return end
    local sq = square :: { number }
    if ((ev.x :: number) - sq[1]) ^ 2 + ((ev.z :: number) - sq[3]) ^ 2 > 50 * 50 then return end
    if active("wall") then progress("wall", 1) end
end)

-- ------------------------------------------------------------ the board

local function line_needs(s: Site): string
    local g = got(s.index)
    local parts = {}
    for _, n in needs(s) do
        local item = n[1] :: string
        local name = string.gsub(string.match(item, ":(.+)$") or item, "_", " ")
        table.insert(parts, `{math.min(g[item] or 0, n[2])}/{n[2]} {name}`)
    end
    return table.concat(parts, ", ")
end

local function show(p: number, told: string?)
    local page = { "# Borgo Campana" }
    if mayor() == "" then
        table.insert(page, "The ogre still dances on the square. Whoever beats him will be the mayor.")
        if told then table.insert(page, "") table.insert(page, `> {told}`) end
        core.page_show(p, "borgo", table.concat(page, "\n"))
        return
    end
    local lv = level()
    table.insert(page, `Level: {LEVELS[lv]} -- mayor: {get("mayor name")}`)
    local names = {}
    for _, n in council() do table.insert(names, n) end
    if #names > 0 then table.insert(page, `Council: {table.concat(names, ", ")}`) end
    local ogre = get("ogre")
    if ogre == "forgiven" then
        table.insert(page, "The ogre works for the village: a site with all it asked for is built at once.")
    else
        table.insert(page, "A site with all it asked for is built at the next dawn.")
    end
    table.insert(page, "")
    table.insert(page, "## Building sites")
    local mine = is_mayor(p)
    local helps = on_council(p)
    local open_n = 0
    for _, i in order do
        if is_open(i) and not built(i) then open_n += 1 end
    end
    local left = 0
    for _, i in order do
        local s = sites[i]
        local name = KIND_NAME[s.kind] or "A building"
        if built(i) then
            continue
        end
        left += 1
        if is_open(i) then
            if complete(s) then
                table.insert(page, `* {name} ({s.x} {s.z}): everything is here, it is being built.`)
            else
                table.insert(page, `* {name} ({s.x} {s.z}): {line_needs(s)}`)
                if helps then table.insert(page, `  [Bring what I have](act:give {i})`) end
            end
        elseif mine and open_n < OPEN then
            table.insert(page, `* {name} ({s.x} {s.z}) [Open this site](act:open {i})`)
        end
    end
    if left == 0 then table.insert(page, "Every building stands again.") end
    if mine and open_n >= OPEN then
        table.insert(page, `({OPEN} sites open at a time: finish one to open another.)`)
    end

    table.insert(page, "")
    table.insert(page, "## Problems")
    local tr = trust()
    table.insert(page, `Trust: {tr} of 100` .. (if tr < 20 then " -- families are leaving" elseif tr < 30
        then " -- taxes come in at half" elseif tr > 75 then " -- taxes come in a quarter more" else ""))
    local list = problems()
    if #list == 0 then table.insert(page, "Nothing troubles the borgo today.") end
    local day = tonumber(get("day")) or 0
    for _, pr in list do
        local k = PROBLEMS[pr.kind]
        local left = pr.due - day
        table.insert(page, `* {k.says} {pr.done}/{k.want}, ` .. (if left <= 1 then "due at the next dawn" else `{left} dawns left`))
        if k.item and helps then table.insert(page, `  [Hand over what I have](act:solve {pr.kind})`) end
    end

    table.insert(page, "")
    table.insert(page, "## Taxes")
    local cash = tonumber(get("taxes")) or 0
    table.insert(page, `{lived()} houses lived in; {cash} rubies in the coffer.`)
    if mine and cash > 0 then table.insert(page, "[Collect the taxes](act:collect)") end

    table.insert(page, "")
    table.insert(page, "## Ordinances")
    local slots = lv - 1
    local on = 0
    for _, l in LAWS do
        if law_on(l.key) then on += 1 end
    end
    table.insert(page, `{on} of {slots} slots (one more for each level).`)
    for _, l in LAWS do
        if law_on(l.key) then
            table.insert(page, `* {l.name}: {l.says}` .. (if mine then ` [Repeal](act:law {l.key})` else ""))
        elseif mine and on < slots then
            table.insert(page, `* {l.name}: {l.says} [Decree](act:law {l.key})`)
        end
    end

    if mine then
        local others = {}
        for k, n in council() do
            if online(k) then table.insert(others, `[Hand the sash to {n}](act:sash {k})`) end
        end
        if #others > 0 then
            table.insert(page, "")
            for _, o in others do table.insert(page, o) end
        end
    end
    if told then
        table.insert(page, "")
        table.insert(page, `> {told}`)
    end
    core.page_show(p, "borgo", table.concat(page, "\n"))
end

-- ------------------------------------------------------------ building

local pending: { [number]: boolean } = {}    -- asked of mods/villages, not yet said done

local function raise(i: number)
    if pending[i] then return end
    pending[i] = true
    core.event.emit("villages:rebuild", { index = i })
end

core.event.on("villages:rebuilt", function(ev)
    local i = ev.index :: number
    pending[i] = nil
    if not ev.done then return end
    set(`built {i}`, "1")
    set(`open {i}`, "")
    local s = sites[i]
    local name = KIND_NAME[ev.kind :: string] or "A building"
    tell_council(`Borgo Campana: {name} stands again.`)
    if s then core.play_sound("villagers:bell", s.x, s.y + 2, s.z) end
    core.log(`borgo: {ev.kind} {i} rebuilt`)
end)

local function try_build(i: number, now: boolean)
    local s = sites[i]
    if s == nil or built(i) or not complete(s) then return end
    if now or get("ogre") == "forgiven" then raise(i) end
end

local function give(p: number, i: number): string
    local s = sites[i]
    if s == nil or built(i) or not is_open(i) then return "That site is not open." end
    local g = got(i)
    local brought = 0
    for _, n in needs(s) do
        local item, want = n[1] :: string, n[2] :: number
        local short = want - (g[item] or 0)
        if short > 0 then
            local took = core.take_item(p, item, short)
            if took > 0 then
                g[item] = (g[item] or 0) + took
                brought += took
            end
        end
    end
    save_got(i, g)
    if brought == 0 then return "You have nothing this site asks for." end
    if complete(s) then
        try_build(i, false)
        return if get("ogre") == "forgiven" then "Everything is here: the ogre is already carrying the beams."
            else "Everything is here: it will stand at dawn."
    end
    return `You brought {brought} things.`
end

-- ------------------------------------------------------------ the day

local function dawn()
    -- Sites waiting for dawn are built; then the taxes.
    for _, i in order do
        if is_open(i) and not built(i) then try_build(i, true) end
    end
    if mayor() == "" then return end
    local day = (tonumber(get("day")) or 0) + 1
    set("day", tostring(day))
    -- A siege with the dead still standing at dawn went bad, whatever its due day.
    if called.siege then
        local alive = 0
        for _, id in called.siege do
            if id ~= 0 and ours(id) then alive += 1 end
        end
        if alive > 0 then
            local l = problems()
            for _, pr in l do
                if pr.kind == "siege" then pr.due = day end
            end
            save_problems(l)
        end
    end
    -- The problems due today went bad.
    local list = problems()
    local kept = {}
    for _, pr in list do
        if pr.due <= day then
            add_trust(-15)
            called[pr.kind] = nil
            tell_council(`Borgo Campana: nobody saw to it -- {PROBLEMS[pr.kind].says}`)
        else
            table.insert(kept, pr)
        end
    end
    -- And maybe a new one: the first in turn that may come and is not there.
    if #kept < 2 and math.random() < 0.6 then
        local have = {}
        for _, pr in kept do have[pr.kind] = true end
        local start = day % #PROBLEM_ORDER
        for k = 0, #PROBLEM_ORDER - 1 do
            local kind = PROBLEM_ORDER[(start + k) % #PROBLEM_ORDER + 1]
            local fits = not have[kind]
            if PROBLEMS[kind].fight and (law_on("curfew") or core.peaceful()) then fits = false end
            if kind == "well" and not built(0) then fits = false end
            if kind == "merchant" and level() < 2 then fits = false end
            if kind == "feast" and get("ogre") ~= "forgiven" then fits = false end
            if kind == "drought" then
                local farm = false
                for _, i in order do
                    if sites[i].kind == "farm" and built(i) then farm = true end
                end
                fits = fits and farm
            end
            if fits then
                table.insert(kept, { kind = kind, due = day + 3, done = 0 })
                tell_council(`A new problem in Borgo Campana -- {PROBLEMS[kind].says}`)
                break
            end
        end
    end
    save_problems(kept)
    -- The families, by trust.
    local empty = tonumber(get("empty")) or 0
    local tr = trust()
    if tr < 20 and empty < houses_built() then
        empty += 1
        tell_council("Borgo Campana: a family leaves; their house stands empty.")
    elseif tr >= 50 and empty > 0 then
        empty -= 1
        tell_council("Borgo Campana: a family comes back.")
    end
    set("empty", tostring(empty))

    local lv = level()
    local t = lived() * LEVEL_TAX[lv]
    if law_on("market") then t = math.floor(t * 1.5) end
    if law_on("light") then t = math.floor(t / 2) end
    if law_on("curfew") and not watch() then t = math.floor(t * 0.75) end
    if tr < 30 then t = math.floor(t / 2) elseif tr > 75 then t = math.floor(t * 1.25) end
    if law_on("feast") and day % 7 == 0 then
        t *= 3
        tell_council("Borgo Campana keeps the patron's feast today: the coffer fills.")
        core.event.emit("borgo:feast", { day = day })
    end
    if t > 0 then set("taxes", tostring((tonumber(get("taxes")) or 0) + t)) end
end
core.event.define("borgo:feast", { fields = { day = "number" }, cancellable = false })

-- ------------------------------------------------------------ events

core.event.on("villages:borgo", function(ev)
    square = { ev.x :: number, ev.y :: number, ev.z :: number }
    sites, order = {}, {}
end)

core.event.on("villages:borgo_site", function(ev)
    local i = ev.index :: number
    sites[i] = { index = i, kind = ev.kind :: string, x = ev.x :: number, y = ev.y :: number, z = ev.z :: number,
                 w = ev.w :: number, d = ev.d :: number }
    table.insert(order, i)
    table.sort(order)
end)

core.event.on("ogre:beaten", function(ev)
    if mayor() ~= "" then return end
    local p = ev.player :: number
    set("mayor", key_of(p))
    set("mayor name", core.player_name(p))
    set("ogre", if ev.forgiven then "forgiven" else "gone")
    set("trust", "50")
    local c: { [string]: string } = {}
    for k in string.gmatch(ev.council :: string, "[^;]+") do
        if k ~= key_of(p) then
            local q = online(k)
            c[k] = if q then core.player_name(q) else "?"
        end
    end
    save_council(c)
    core.notice(p, "You are the mayor of Borgo Campana: the notice board on the square says what to rebuild.")
    for k in c do
        local q = online(k)
        if q then core.notice(q, "You sit on the council of Borgo Campana.") end
    end
    core.log(`borgo: {core.player_name(p)} is the mayor`)
end)

core.event.on("core:used", function(ev)
    if ev.cancel or ev.id ~= BOARD then return end
    ev.cancel = true
    show(ev.player :: number)
end)

core.event.on("core:page_open", function(ev)
    show(ev.player :: number)
end)

core.event.on("core:page_action", function(ev)
    local p = ev.player :: number
    local verb, found = string.match(ev.id :: string, "^(%S+)%s*(.*)$")
    local arg: string = found or ""
    local told: string? = nil
    if verb == "give" and on_council(p) then
        told = give(p, tonumber(arg) or -99)
    elseif verb == "open" and is_mayor(p) then
        local i = tonumber(arg) or -99
        local n = 0
        for _, j in order do
            if is_open(j) and not built(j) then n += 1 end
        end
        if sites[i] and not built(i) and n < OPEN then
            set(`open {i}`, "1")
            told = "The site is open."
        end
    elseif verb == "solve" and on_council(p) then
        told = hand_over(p, arg)
    elseif verb == "collect" and is_mayor(p) then
        local cash = tonumber(get("taxes")) or 0
        if cash > 0 then
            local gave = core.give_item(p, "ore:ruby", cash)
            set("taxes", tostring(cash - gave))
            told = `You collect {gave} rubies.`
        end
    elseif verb == "law" and is_mayor(p) then
        local laws = {}
        for k in string.gmatch(get("laws"), "[^;]+") do laws[k] = true end
        local on = 0
        for _ in laws do on += 1 end
        if laws[arg] then
            laws[arg] = nil
            told = "Repealed."
        elseif on < level() - 1 then
            laws[arg] = true
            told = "Decreed."
            if arg == "lanterns" and not built(-1) then raise(-1) end
        end
        local list = {}
        for k in laws do table.insert(list, k) end
        set("laws", table.concat(list, ";"))
    elseif verb == "sash" and is_mayor(p) then
        local c = council()
        if c[arg] and online(arg) then
            local q = online(arg) :: number
            c[arg] = nil
            c[mayor()] = get("mayor name")
            set("mayor", arg)
            set("mayor name", core.player_name(q))
            save_council(c)
            core.notice(q, "You are the mayor of Borgo Campana now.")
            told = `{core.player_name(q)} wears the sash now.`
        end
    end
    show(p, told)
end)

-- What tools/borgo_shot.sh asks for a test, as an admin's /borgo would: "problema <kind>", "alba" (a dawn now),
-- "fiducia <n>", "legge <key>" (decreed), "consegna <kind>" (the player's bag handed over as the page's button
-- does), "uccidi" (every creature a problem called struck down), "stato" (all that in the log).
core.event.define("borgo:test", { fields = { player = "number", what = "string" }, cancellable = false })
local function test(p: number, words: string)
    local what, found = string.match(words, "^(%S+)%s*(.*)$")
    local rest: string = found or ""
    if what == "problema" and PROBLEMS[rest] then
        local list = problems()
        table.insert(list, { kind = rest, due = (tonumber(get("day")) or 0) + 3, done = 0 })
        save_problems(list)
    elseif what == "consegna" then
        hand_over(p, rest)
    elseif what == "uccidi" then
        for _, ids in called do
            for _, id in ids do
                if id ~= 0 then core.mob_hurt(id, 1000, 0, 0) end
            end
        end
    elseif what == "alba" then
        dawn()
    elseif what == "fiducia" and tonumber(rest) then
        set("trust", rest)
    elseif what == "legge" then
        set("laws", if get("laws") == "" then rest else `{get("laws")};{rest}`)
    end
    core.log(`borgo: test {words}: day {get("day")}, trust {trust()}, problems "{get("problems")}", `
        .. `empty {get("empty")}, taxes {get("taxes")}, laws "{get("laws")}"`)
end
core.event.on("borgo:test", function(ev)
    test(ev.player :: number, ev.what :: string)
end)

core.event.on("core:command", function(ev)
    if ev.name ~= "borgo" then return end
    local p = ev.player :: number
    local what = string.match(ev.args or "", "%S+") or ""
    if what == "sindaco" and core.has_perm(p, "admin") then
        set("mayor", key_of(p))
        set("mayor name", core.player_name(p))
        core.chat(p, "You are the mayor of Borgo Campana (for a test).")
        return
    end
    if what == "problema" and core.has_perm(p, "admin") then
        local kind = string.match(ev.args or "", "%S+%s+(%a+)") or ""
        if PROBLEMS[kind] then
            test(p, `problema {kind}`)
            core.chat(p, `A problem for Borgo Campana: {kind}.`)
        else
            core.chat(p, "Problems: prowlers, siege, well, drought, wall, merchant, feast.")
        end
        return
    end
    if what == "via" and core.has_perm(p, "admin") then
        for _, k in { "mayor", "mayor name", "council", "laws", "taxes", "day", "ogre", "trust", "problems", "empty" } do
            set(k, "")
        end
        for _, i in order do
            set(`built {i}`, "")
            set(`open {i}`, "")
            set(`got {i}`, "")
        end
        core.chat(p, "Borgo Campana has no mayor and nothing rebuilt (the blocks stay as they are).")
        return
    end
    if square then
        local sq = square :: { number }
        core.chat(p, `Borgo Campana: {sq[1]} {sq[2]} {sq[3]}; mayor: {if mayor() == "" then "nobody yet" else get("mayor name")}.`)
    else
        core.chat(p, "Borgo Campana is not known yet.")
    end
end)

-- The board stands on the square's west side, where a village's errands board would; put back if it is gone.
local clock, last_tod = 0.0, -1.0
core.event.on("core:tick", function(ev)
    clock += ev.dt :: number
    if math.floor(clock) == math.floor(clock - (ev.dt :: number)) then return end
    local tod = core.time_of_day()
    if last_tod >= 0 and last_tod < 0.25 and tod >= 0.25 then dawn() end
    last_tod = tod
    if mayor() ~= "" then
        for _, kind in { "prowlers", "siege" } do
            if active(kind) then call(kind, tod) end
        end
        if law_on("curfew") and square and math.floor(clock) % 2 == 0 then
            local sq = square :: { number }
            for _, id in core.mob_ids(sq[1], sq[2], sq[3], CURFEW_R) do
                if NIGHT[core.mob_kind(id)] then core.mob_remove(id) end
            end
        end
    end
    if square and math.floor(clock) % 5 == 0 then
        local sq = square :: { number }
        local x, z = sq[1] - 3, sq[3]
        local y = sq[2]
        if core.loaded(x, y, z) then
            -- On the square's floor: the first free cell over a solid one, near its height.
            for yy = y + 3, y - 3, -1 do
                local b = core.get_block(x, yy, z)
                local under = core.get_block(x, yy - 1, z)
                if b == BOARD then break end
                if b ~= nil and under ~= nil and not core.node_solid(b) and core.node_solid(under) then
                    core.set_block(x, yy, z, BOARD)
                    core.set_facing(x, yy, z, 1)
                    break
                end
            end
        end
    end
end)
