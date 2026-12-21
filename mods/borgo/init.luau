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
core.command("borgo", "[sindaco|via] -- Borgo Campana: where it is, who its mayor is (admin: sindaco makes you mayor)")

local OPEN = 2
local LEVELS = { "Rovine", "Borgo", "Paese", "Citta'" }
local LEVEL_TAX = { 0, 1, 2, 3 }
type Law = { key: string, name: string, says: string }
local LAWS: { Law } = {
    { key = "market", name = "Saturday market", says = "taxes half again" },
    { key = "lanterns", name = "Lanterns in the square", says = "the lamps lit, for free" },
    { key = "feast", name = "The patron's feast", says = "every seventh dawn the taxes three times over" },
    { key = "light", name = "Light tax", says = "taxes halved, every site asks a quarter less" },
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
    table.insert(page, "## Taxes")
    local cash = tonumber(get("taxes")) or 0
    table.insert(page, `{houses_built()} houses lived in; {cash} rubies in the coffer.`)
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
    local lv = level()
    local t = houses_built() * LEVEL_TAX[lv]
    if law_on("market") then t = math.floor(t * 1.5) end
    if law_on("light") then t = math.floor(t / 2) end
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
    if what == "via" and core.has_perm(p, "admin") then
        for _, k in { "mayor", "mayor name", "council", "laws", "taxes", "day", "ogre" } do set(k, "") end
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
