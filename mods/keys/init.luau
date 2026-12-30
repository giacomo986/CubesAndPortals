--!strict
-- keys: the seven keys of the ending (docs/STORY.md).
--
-- The player is the engineer. His unfinished machine split the world into the
-- themed worlds to keep a world-eating entity out, and took his memory with
-- it. Each key is a part of the machine and a memory of his: one is hidden in
-- each themed world behind a trial, and l'Ospite, a sentinel of the entity,
-- waits in the laboratory for whoever brings all seven. This mod is linked
-- into every one of those worlds and into the sandbox. Everywhere it
-- registers the seven keys (items, one each, carried from room to room in the
-- bag like anything else) and /journal, which reads again the memory of every
-- key held. A world's trial says it is passed (event keys:earned) and its key
-- waits on an altar by the way out; taking it shows its memory.
--
-- In the sandbox it also wakes each player the first time (a line; the opening
-- page waits in a question mark by the spawn),
-- and in each themed world says a line the first time a player comes in.
local WORLDS = { "pista", "inferno", "arena", "arpg", "chambers", "backrooms", "parkour" }

local TITLE: { [string]: string } = {
    pista = "Chiave della Corsa",
    inferno = "Chiave del Fuoco",
    arena = "Chiave dell'Assedio",
    arpg = "Chiave della Cripta",
    chambers = "Chiave della Prova",
    backrooms = "Chiave dell'Uscita",
    parkour = "Chiave della Vetta",
}

-- What each key gives back: a memory, in the first person, the player's own.
-- Each also says what that key will be for in the laboratory. Italian only:
-- long text is laid out on the server, which does not know the player's
-- language (docs/STORY.md).
local PAGE: { [string]: string } = {
    pista = "Questa pista l'ho tracciata io, attraverso l'Inferno, per provare i motori della "
        .. "macchina. Il tempo da battere e' il mio, quello di prima. Adesso ricordo perche' "
        .. "correvo: quando il laboratorio e' crollato, l'unica via era la galleria nord, su un "
        .. "kart. Servira' di nuovo.",
    inferno = "Il fuoco. Ricordo il calore del nucleo la prima volta che la macchina si e' "
        .. "accesa: questo mondo e' quel nucleo, rimasto scoperto. Le sentinelle dell'Entita' "
        .. "temono il fuoco che non consuma. Nel laboratorio l'Ospite si ritira nella lava: con "
        .. "questa chiave ci cammino dentro senza bruciare.",
    arena = "La base. Il mio primo tentativo di tenere chiusa la breccia: sette ondate, e alla "
        .. "fine una delle sue sentinelle. Ricordo il rumore delle armi che non servivano a "
        .. "niente. Le sole che l'abbiano scalfita sono rimaste qui.",
    arpg = "Sotto le rovine c'e' una cripta che non ho costruito io. Quando il mondo si e' "
        .. "spezzato e' risalita da molto in basso, piu' antica di tutti noi. Il Custode che la "
        .. "abita fa la guardia per l'Entita'. Il gelo che lo rallenta rallentera' anche "
        .. "l'Ospite, quando prende l'ultima forma.",
    chambers = "Le camere bianche: il mio laboratorio di prova, i miei portali. Qui ho capito "
        .. "che dietro lo spazio c'e' una quarta direzione, e da li' ho visto l'Entita' per la "
        .. "prima volta: una forma che cambiava senza muoversi. Cio' che entra da un portale "
        .. "esce dall'altro. Anche le sfere dell'Ospite.",
    backrooms = "Questo non e' un mondo: e' lo spazio fra i pezzi, dove la macchina ha cucito "
        .. "male. Mi ci sono perso per giorni. L'Entita' viene da un posto cosi', dove la luce "
        .. "non arriva. Quando l'Ospite spegnera' le luci seguiro' il suono, non gli occhi. La "
        .. "torcia che mi ha riportato fuori e' rimasta all'uscita.",
    parkour = "Ricordo la caduta. Quando la breccia si e' allargata il pavimento del "
        .. "laboratorio e' sprofondato, e io con lui. Mi sono aggrappato alle travi, ho corso "
        .. "sui muri. Allora per paura. Adesso so farlo apposta.",
}

local ALL_SEVEN = "Ricordo quasi tutto. Avevo visto l'Entita' divorare un mondo dopo l'altro, e "
    .. "costruivo una macchina per fermarla. Un incidente mi ha costretto ad accenderla "
    .. "incompleta. La leva l'ho abbassata io: il mondo si e' spezzato, e io con lui. I pezzi "
    .. "l'hanno lasciata fuori, non per sempre. L'Ospite e' la sua sentinella, alla breccia del "
    .. "laboratorio, e le sette chiavi aprono la porta. Da li' si finisce la macchina. Di me "
    .. "manca ancora un pezzo."

-- The first time a player is in the sandbox. Other players are copies of the
-- same engineer, split with the world: the last lines are for them.
local WAKE = "Ti svegli sull'erba, la testa vuota. Non sai come ti chiami ne' come sei "
    .. "arrivato qui. Le mani sanno fare cose che la testa non ricorda: scavare, costruire, "
    .. "accendere un fuoco. Qua e la', archi di pietra si aprono su mondi che non dovrebbero "
    .. "esistere, e ognuno ha qualcosa di familiare. Nella mente, una frase sola, con la tua "
    .. "voce: ritrova le chiavi, ritrova te stesso."
local WAKE_OTHERS = "Se incontri qualcuno con il tuo stesso sguardo, non e' un sogno. Quando "
    .. "il mondo si e' spezzato, ti sei spezzato anche tu."
-- What a player says on waking, as on coming into a themed world (FIRST): the
-- page itself waits in the question mark beside them (below).
local WAKE_LINE = "Erba, cielo, archi di pietra... e io chi sono? Non ricordo nemmeno il mio nome."

-- A line the first time a player comes into each themed world: something
-- comes back before the memory does. Notices, so translated whole.
local FIRST: { [string]: string } = {
    pista = "Questo odore di gomma e di asfalto... l'ho gia' sentito.",
    inferno = "Questo caldo mi e' familiare. Troppo familiare.",
    arena = "Queste mura le ho alzate io. Non ricordo quando.",
    arpg = "Rovine. Qualcosa, sotto, mi aspetta da molto tempo.",
    chambers = "Pareti bianche, luce fredda. Mi sento a casa, e non so perche'.",
    backrooms = "Il ronzio delle lampade. Ci sono gia' stato, e non volevo tornarci.",
    parkour = "Guardare in basso mi fa girare la testa. Sono gia' caduto, qui.",
}

-- The question mark over the spawn (tools/make_keys_question.py): only ever on
-- show, nobody holds it.
core.register_item("keys:question", 1, "", 0, 1.0, "")
core.register_model("keys:question_held", "question_held.gltf")

for _, w in WORLDS do
    core.register_item(`keys:{w}`, 1, "", 0, 1.0, "")
    core.register_model(`keys:{w}_held`, `{w}_held.gltf`)   -- tools/make_held_models.py
end

local function item_of(w: string): string return `keys:{w}` end

-- A paragraph cut into lines for a panel: about 4.5 characters a cell.
local function wrap(text: string, width: number): { string }
    local lines, line = {}, ""
    for word in string.gmatch(text, "%S+") do
        if #line > 0 and #line + 1 + #word > width then
            table.insert(lines, line)
            line = word
        else
            line = if #line > 0 then line .. " " .. word else word
        end
    end
    if #line > 0 then table.insert(lines, line) end
    return lines
end

-- One panel per player, as mods/chess has them: a panel's contents are its mod's.
local function show_pages(player: number, heading: string, pages: { { string } })
    local name = `keys:p{player}`
    local rows = 1
    local blocks: { { string } } = {}
    for _, p in pages do
        local lines = wrap(p[2], 92)
        table.insert(blocks, lines)
        rows += (if p[1] ~= "" then 1 else 0) + #lines
    end
    core.ui_define(name, 24, 1.6 + rows * 0.62 + 1.6)
    core.ui_label(name, 0.5, 0.4, heading)
    local y = 1.3
    for i, p in pages do
        if p[1] ~= "" then
            core.ui_label(name, 0.5, y, p[1])
            y += 0.7
        end
        for _, l in blocks[i] do
            core.ui_label(name, 0.9, y, l)
            y += 0.62
        end
        y += 0.3
    end
    core.ui_button(name, "close", 9.5, y + 0.2, 5, 1.1, "Chiudi")
    core.ui_show(name, true, player)
end

core.event.on("core:ui_click", function(ev)
    if string.sub(ev.panel, 1, 6) == "keys:p" and ev.id == "close" then
        core.ui_show(ev.panel, false, ev.player)
    end
end)

-- The keys a player holds now.
local function held(player: number): { string }
    local got = {}
    for _, w in WORLDS do
        if core.bag_count(player, item_of(w)) > 0 then table.insert(got, w) end
    end
    return got
end

-- What another mod has to add to the diary, asked for each time it is opened:
-- it hears keys:pages and answers, there and then, with a keys:page for each
-- paragraph (mods/miccia: Pepe's tests).
core.event.define("keys:pages", { fields = { player = "number" }, cancellable = false })
core.event.define("keys:page", { fields = { title = "string", text = "string" }, cancellable = false })
local added: { { string } } = {}
core.event.on("keys:page", function(ev) table.insert(added, { ev.title, ev.text }) end)

core.command("journal", "-- the memories of the keys you carry")
core.event.on("core:command", function(ev)
    if ev.name ~= "journal" then return end
    local pages = {}
    for _, w in held(ev.player) do table.insert(pages, { TITLE[w], PAGE[w] }) end
    local keys = #pages
    added = {}
    core.event.emit("keys:pages", { player = ev.player })
    if keys == 0 and #added == 0 then
        core.notice(ev.player, "Non porti nessuna chiave. Ce n'e' una in ogni mondo dietro i portali.")
        return
    end
    if keys == 7 then table.insert(pages, { "L'ultimo ricordo", ALL_SEVEN }) end
    for _, p in added do table.insert(pages, p) end
    show_pages(ev.player, "I tuoi ricordi", pages)
end)

-- Who has held which key, by identity (the name for somebody without one).
local function who(player: number): string
    local key = core.player_key(player)
    return if key ~= "" then key else "name:" .. core.player_name(player)
end

-- =================================================================== key altars

-- The level each player here came for by a survival site, and what is done
-- when it is done: both in "levels" below, the trial's handler asks first.
type Level = { site: string, d: number, room: string, slot: number, done: boolean? }
local level_of: { [number]: Level } = {}
local done: (number, Level) -> () = function(_, _) end

-- A trial does not hand its key over: it says it is passed with
--   core.event.emit("keys:earned", { player = p, key = "parkour" })
-- and the key waits on an altar beside the world's way out (every way out is
-- at the end of its trial): walking up to it puts it in the bag, once at a
-- time, for whoever has passed the trial here. Walking, not a click: in these
-- worlds the right button is a gun's or the rope's. Who passed is kept (storage
-- "won:<who>"), so leaving or dying before taking it loses nothing.
local ALTAR = core.register_node("keys:altar", 230, 190, 70, true, 10, "", 0, 0, "stone")
core.node_box(ALTAR, 0.15, 0, 0.15, 0.85, 0.9, 0.85)

local won: { [string]: { [string]: boolean } } = {}
local function passed(player: number): { [string]: boolean }
    local id = who(player)
    local got = won[id]
    if got == nil then
        got = {}
        for w in string.gmatch(core.storage_get("won:" .. id), "[^,]+") do got[w] = true end
        won[id] = got
    end
    return got
end

core.event.define("keys:earned", {
    fields = { player = "number", key = "string" },
    cancellable = false,
})
core.event.on("keys:earned", function(ev)
    -- By a survival site: the world's own trial stood in for its level.
    local lv = level_of[ev.player]
    if lv then
        done(ev.player :: number, lv)
        if lv.d < 4 then return end
    end
    if TITLE[ev.key] == nil then return end   -- the front's and the assault's: no key
    local got = passed(ev.player)
    if got[ev.key] then return end
    got[ev.key] = true
    local list = {}
    for w in got do table.insert(list, w) end
    core.storage_set("won:" .. who(ev.player), table.concat(list, ","))
    core.notice(ev.player, `Prova superata. La {TITLE[ev.key]} ti aspetta sul piedistallo accanto all'uscita.`)
end)

-- The laboratory says l'Ospite is beaten with
--   core.event.emit("keys:ending", { player = p })
-- and it is kept for every room (shared storage "ending:<who>"): the front
-- opens to that player in the sandbox (below).
core.event.define("keys:ending", {
    fields = { player = "number" },
    cancellable = false,
})
core.event.on("keys:ending", function(ev)
    core.shared_storage_set("ending:" .. who(ev.player), "1")
end)

-- Somebody come up to the altar: the key if the trial is passed, else said
-- what is missing.
local function at_altar(player: number)
    local any = false
    for w in passed(player) do
        any = true
        if core.bag_count(player, item_of(w)) == 0 then
            core.give_item(player, item_of(w), 1)
            core.notice(player, `Hai preso la {TITLE[w]}. Un ricordo torna: /journal per rileggerlo.`)
            show_pages(player, "Un ricordo", { { TITLE[w], PAGE[w] } })
        end
    end
    if not any then
        core.notice(player, "Un incavo a forma di chiave, vuoto. La prova non e' ancora superata.")
    end
end
core.event.on("core:pre_break", function(ev)
    if ev.id == ALTAR then ev.cancel = true end
end)

-- ===================================================================== levels
--
-- Behind a survival site (mods/gates) a world builds a level of its own for
-- that site, at a difficulty d of 1 to 10. Who walked in carries the site
-- (core.player_carried "site=<id> d=<d> s=<seed> t=<room>"); here it gets a
-- SLOT, a square of the world 2048 across kept for that site (shared storage
-- "inst:<site>"), slot 0 being the world's own trial where it always was. Then
--   keys:level { player, slot, d, seed, ox, oz }   -- cancellable
-- asks the world to build the slot's level from (ox, oz) and take the player
-- there: a world that does cancels it, and answers
--   keys:start { player, slot, ex, ey, ez }
-- with its way out: a hole one wide and two high at (ex, ey, ez), facing +x,
-- 8 to 20 from where the level starts and hidden -- the two cells at ex + 1
-- are the level's own wall, and the cell over them a dark lamp (keys:hint),
-- the one sign of it. A world that does not answer keeps the player in its
-- own trial, which counts the same.
--   keys:cleared { player, slot }
-- says the level is done: the wall opens, the lamp lights, the way out (this
-- world's first mouth back to the sandbox, moved there) unseals for that
-- player, a reward waits for them at their site (shared "reward:<who>",
-- mods/gates hands it over), and the world's key is theirs if d >= 4 -- or
-- whatever d in the world's own trial reached from the plaza.

local HINT = core.register_node("keys:hint", 70, 74, 66, true, 0, "", 0, 0, "stone")
local HINT_LIT = core.register_node("keys:hint_lit", 120, 230, 140, true, 12, "", 0, 0, "stone")
core.event.define("keys:level", {
    fields = { player = "number", slot = "number", d = "number", seed = "number", ox = "number", oz = "number" },
    cancellable = true,
})
core.event.define("keys:start", {
    fields = { player = "number", slot = "number", ex = "number", ey = "number", ez = "number" },
    cancellable = false,
})
core.event.define("keys:cleared", { fields = { player = "number", slot = "number" }, cancellable = false })

local exit_of: { [number]: { number } } = {}   -- each slot's way out, once its world said

local function cleared(site: string, player: number): boolean
    return core.shared_storage_get(`cleared:{site}:{who(player)}`) ~= ""
end

-- A slot's way out, said by its world (and kept, for after a restart).
local function exit_at(slot: number): { number }?
    local e = exit_of[slot]
    if e == nil then
        local x, y, z = string.match(core.storage_get(`exit:{slot}`), "(-?%d+),(-?%d+),(-?%d+)")
        if x then
            e = { tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0 }
            exit_of[slot] = e
        end
    end
    return e
end

-- Somebody arrived: a slot for the site they came by, and its world asked.
local function arrived(player: number)
    local line = core.player_carried(player)
    local site = string.match(line, "site=([^ ]+)")
    local d = tonumber(string.match(line, "d=(%d+)") or "")
    local seed = tonumber(string.match(line, "s=(%d+)") or "") or 0
    local room = string.match(line, "t=([^ ]+)") or ""
    if site == nil or d == nil then
        level_of[player] = nil
        return
    end
    local slot = tonumber(core.shared_storage_get("inst:" .. site))
    if slot == nil then
        slot = (tonumber(core.shared_storage_get("inst:next:" .. room)) or 1)
        core.shared_storage_set("inst:next:" .. room, tostring(slot + 1))
        core.shared_storage_set("inst:" .. site, tostring(slot))
    end
    level_of[player] = { site = site, d = d, room = room, slot = slot :: number }
    local ox, oz = 8192 + ((slot :: number) % 16) * 2048, ((slot :: number) // 16) * 2048
    local taken = core.event.emit("keys:level",
        { player = player, slot = slot, d = d, seed = seed, ox = ox, oz = oz })
    core.log(`keys: {core.player_name(player)} by {site} (d {d}): slot {slot}, `
        .. (if taken then "its level" else "the world's own trial"))
end

core.event.on("keys:start", function(ev)
    exit_of[ev.slot] = { ev.ex, ev.ey, ev.ez }
    core.storage_set(`exit:{ev.slot}`, `{ev.ex},{ev.ey},{ev.ez}`)
    -- Hidden: the level's wall stands in front of it, the dark lamp over --
    -- lit, and the wall gone, once anybody has opened it.
    local open = core.storage_get(`opened:{ev.slot}`) == "1"
    core.set_block(ev.ex + 1, ev.ey + 2, ev.ez, if open then HINT_LIT else HINT)
    if open then
        core.set_block(ev.ex + 1, ev.ey, ev.ez, 0)
        core.set_block(ev.ex + 1, ev.ey + 1, ev.ez, 0)
    end
end)

done = function(player: number, lv: Level)
    if lv.done then return end   -- a trial may say it twice
    lv.done = true
    local first = not cleared(lv.site, player)
    core.log(`keys: {core.player_name(player)} has done {lv.site} (d {lv.d}, slot {lv.slot})`)
    core.shared_storage_set(`cleared:{lv.site}:{who(player)}`, "1")
    local pending = core.shared_storage_get("reward:" .. who(player))
    core.shared_storage_set("reward:" .. who(player),
        pending .. `{lv.room} {lv.d} {if first then 1 else 0} {lv.site};`)
    local e = exit_at(lv.slot)
    if e then
        core.set_block(e[1] + 1, e[2], e[3], 0)
        core.set_block(e[1] + 1, e[2] + 1, e[3], 0)
        core.set_block(e[1] + 1, e[2] + 2, e[3], HINT_LIT)
        core.storage_set(`opened:{lv.slot}`, "1")
        core.play_sound("keys:rumble", e[1] + 0.5, e[2] + 1, e[3] + 0.5)
    end
    local own = if TITLE[lv.room] then lv.room else ""
    if lv.d >= 4 and own ~= "" and core.bag_count(player, item_of(own)) == 0 then
        core.give_item(player, item_of(own), 1)
        core.notice(player, `Livello superato. Hai la {TITLE[own]}; la ricompensa ti aspetta al portale.`)
    elseif lv.d < 4 then
        core.notice(player, "Livello superato. La ricompensa ti aspetta al portale; le chiavi sono "
            .. "nei livelli di difficolta' 4 e oltre.")
    else
        core.notice(player, "Livello superato. La ricompensa ti aspetta al portale.")
    end
    core.notice(player, "Qualcosa si e' aperto vicino all'ingresso.")
end

core.event.on("keys:cleared", function(ev)
    local lv = level_of[ev.player]
    if lv and lv.slot == ev.slot then done(ev.player :: number, lv) end
end)

-- =================================================================== ways out
--
-- Every world's way home at the end of it is not its way in (asked for,
-- 2026-10-10): in a themed world, an opening past the first that leads to the
-- sandbox is its way out, and it comes out at that world's arch, a row of them
-- on the plaza's north edge -- a mouth of its own (--portal-to @pista/3 ...),
-- so the arch looks into the world's way out and leads there too.
--
-- Both ends are sealed in red to whoever has not won that world (asked for,
-- 2026-10-10; core.portal_seal, per player): the way out until its trial is
-- passed here, the arch until the sandbox has seen its key in their bag. The
-- membrane parts for them alone.

-- ALL_OPEN unseals every world for everybody, to test without winning
-- anything: the ways out, the arches, the front, the assault and the
-- laboratory's gate. false is the game as it ships.
local ALL_OPEN = false

local HUB = false     -- the sandbox: leads to other rooms, never to "sandbox"
local EXITS: { number } = {}
for k = 0, 15 do
    local r = core.portal_room(k)
    if r == "sandbox" then
        if k > 0 then table.insert(EXITS, k) end
    elseif r ~= "" then
        HUB = true
    end
end
if #EXITS > 0 then HUB = false end

-- /giveup: giving up this world's trial -- the body dies, comes back at
-- the world's spawn, which faces the way in (opening 0), and is then walked
-- through it: put just before its plane and next tick just past it, which the
-- crossing takes as a step in. Out on the sandbox, by this world's gate.
if not HUB and #EXITS > 0 then
    local giving: { [number]: number } = {}   -- 1 dead, 2 before the opening, 3 through
    core.command("giveup", "-- give up this world's trial: you die and come back out of the way in")
    core.event.on("core:command", function(ev)
        if ev.name ~= "giveup" then return end
        core.chat(ev.player, "Ti sei arreso: torni fuori dall'ingresso del mondo.")
        for _ = 1, 100 do
            local hp = core.health(ev.player)
            if hp <= 0 or core.damage(ev.player, hp) == 0 then break end
        end
        giving[ev.player] = 1
    end)
    core.event.on("core:tick", function(_)
        for p, step in giving do
            local sx, sy, sz = core.world_spawn()
            local hp = core.health(p)
            if sx == nil or hp == nil then giving[p] = nil; continue end
            if hp <= 0 then continue end   -- not back yet
            local ox, oz = core.get_portal(0, 0), core.get_portal(0, 2)
            local dx, dz = ox - sx, oz - sz
            local d = math.sqrt(dx * dx + dz * dz)
            if d < 0.01 then giving[p] = nil; continue end
            dx, dz = dx / d, dz / d
            if step == 1 then
                core.player_place(p, ox - dx * 0.6, sy, oz - dz * 0.6, dx, 0, dz)
                giving[p] = 2
            elseif step == 2 then
                core.player_place(p, ox + dx * 0.15, sy, oz + dz * 0.15, dx, 0, dz)
                giving[p] = 3
            else
                giving[p] = nil
            end
        end
    end)
end

if not HUB and #EXITS > 0 then
    local by_altar: { [number]: boolean } = {}
    local on_altar: { [number]: number } = {}   -- the key shown over each, by exit
    local home: { number }? = nil   -- where the way out stands for the world's own trial
    local out_at = ""               -- where it stands now
    core.event.on("core:tick", function(_)
        -- Not in the laboratory, whose way out ends the game, not a trial;
        -- nor in the assault, whose way out is its own (assault_game).
        if core.node_id("lab:seal") ~= 0 or core.node_id("assault_core:seal") ~= 0 then return end
        -- The way out goes to the hidden niche of the level of whoever is
        -- nearest one, or back where the world's own trial has it.
        local k = EXITS[1]
        if home == nil then
            local h = { core.get_portal(k, 0), core.get_portal(k, 1), core.get_portal(k, 2) }
            home, out_at = h, `{h[1]},{h[2]},{h[3]}`
        end
        local want, best = home :: { number }, math.huge
        for _, p in core.players() do
            local px, _, pz = core.player_pos(p)
            local lv = level_of[p]
            local e = if lv and lv.slot > 0 then exit_at(lv.slot) else nil
            if px and e then
                local dd = (px - e[1]) ^ 2 + (pz - e[3]) ^ 2
                if dd < best then want, best = { e[1] + 0.5, e[2] + 1, e[3] + 0.5 }, dd end
            end
        end
        local key = `{want[1]},{want[2]},{want[3]}`
        if key ~= out_at and core.portal_place(k, want[1], want[2], want[3], 1, 1, 0.5, 1.0) then
            out_at = key
        end
        for _, p in core.players() do
            local x, y, z = core.player_pos(p)
            if x == nil then continue end
            local lv = level_of[p]
            local won = if lv then cleared(lv.site, p) else next(passed(p)) ~= nil
            for _, portal in EXITS do core.portal_seal(p, portal, not (won or ALL_OPEN)) end
            -- The altar, one forward and two to the side of each way out (all
            -- face +x), put back while anybody is near: a world's own stages
            -- write over what is set before its columns are made.
            local by = false
            for i, portal in EXITS do
                -- Where the way out stands for the world's own trial, even
                -- while the first one is at a level's niche.
                local hx = if i == 1 and home then home[1] else core.get_portal(portal, 0)
                local hy = if i == 1 and home then home[2] else core.get_portal(portal, 1)
                local hz = if i == 1 and home then home[3] else core.get_portal(portal, 2)
                local ax = math.floor(hx) + 1
                local ay = math.floor(hy) - 1
                local az = math.floor(hz) + 2
                if (x - ax) ^ 2 + (z - az) ^ 2 < 40 * 40 and core.get_block(ax, ay, az) ~= ALTAR then
                    core.set_block(ax, ay, az, ALTAR)
                end
                if (x - ax - 0.5) ^ 2 + (z - az - 0.5) ^ 2 < 1.8 * 1.8 and math.abs(y - ay) < 1.5 then by = true end
            end
            if by and not by_altar[p] then at_altar(p) end
            by_altar[p] = by
        end
        -- Over each altar, hanging, the key waiting there: one passed here by
        -- somebody who has not got it yet (core.show_item).
        local waiting = 0
        for _, p in core.players() do
            for w in passed(p) do
                if core.bag_count(p, item_of(w)) == 0 then waiting = core.item_id(item_of(w)) end
            end
        end
        for i, portal in EXITS do
            if on_altar[i] ~= waiting then
                local hx = if i == 1 and home then home[1] else core.get_portal(portal, 0)
                local hy = if i == 1 and home then home[2] else core.get_portal(portal, 1)
                local hz = if i == 1 and home then home[3] else core.get_portal(portal, 2)
                if core.show_item(math.floor(hx) + 1, math.floor(hy), math.floor(hz) + 2, waiting) then
                    on_altar[i] = waiting
                end
            end
        end
    end)
end

-- Who came into a themed world since the last tick, and by which site: in
-- every one, the front's too, which has no way out of its own.
if not HUB then
    local here: { [number]: boolean } = {}
    core.event.on("core:tick", function(_)
        local now: { [number]: boolean } = {}
        for _, p in core.players() do
            now[p] = true
            if not here[p] then arrived(p) end
        end
        for p in here do
            if not now[p] then level_of[p] = nil end
        end
        here = now
    end)
end

-- The sandbox's arches: mouth k past the gates (8..15) and the room it leads
-- to, placed facing the plaza once the world runs.
local ARCHES: { { k: number, room: string } } = {}

if HUB then
    -- One spot per world the gates lead to, in a row along the plaza's north
    -- edge (z 96; the plaza is 20..100 both ways), in the gates' order: the
    -- same spots as before the arches were mouths, so a world built then keeps
    -- its frames. Built every start, as mods/gates is.
    local EXIT_FRAME = core.register_node("keys:exit_frame", 200, 204, 212, true, 0, "", 0, 0, "stone")
    local EXIT_LAMP = core.register_node("keys:exit_lamp", 120, 230, 140, true, 12, "", 0, 0, "stone")
    local SPOT: { [string]: number } = {}
    local n = 0
    for k = 0, 7 do
        local r = core.portal_room(k)
        if r ~= "" and SPOT[r] == nil then
            SPOT[r] = 24 + n * 8
            n += 1
        end
    end
    for k = 8, 15 do
        local r = core.portal_room(k)
        local x = SPOT[r]
        if x == nil then continue end
        table.insert(ARCHES, { k = k, room = r })
        -- No plaza (survival): mods/gates puts each arch beside its world's site.
        if core.plaza() == nil then continue end
        local y, z = 21, 96
        -- The frame round a hole one wide and two high, the opening's size at
        -- the far end; a floor out in front of it.
        for dy = 0, 3 do
            for dx = -2, 2 do
                local hole = dx == 0 and dy <= 1
                core.set_block(x + dx, y + dy, z, if hole then 0 else EXIT_FRAME)
            end
        end
        for dx = -2, 2 do core.set_block(x + dx, y + 4, z, EXIT_FRAME) end
        core.set_block(x, y + 4, z, EXIT_LAMP)
        for dx = -1, 1 do
            for dz = 0, 3 do core.set_block(x + dx, y - 1, z - dz, EXIT_FRAME) end
            for dy = 0, 3 do
                for dz = 1, 3 do core.set_block(x + dx, y + dy, z - dz, 0) end
            end
        end
        core.set_portal(k, x + 0.5, y + 1, z + 0.5)
    end

    -- Turned to face the plaza (-z) once the openings exist: set_portal only
    -- moves a centre. Asked again until it takes.
    local placed = if core.plaza() == nil then #ARCHES else 0
    core.event.on("core:tick", function(_)
        if placed >= #ARCHES then return end
        placed = 0
        for _, a in ARCHES do
            local x, y, z = core.get_portal(a.k, 0), core.get_portal(a.k, 1), core.get_portal(a.k, 2)
            if core.portal_place(a.k, x, y, z, 0, -1, 0.5, 1.0) then placed += 1 end
        end
    end)
end

-- What was won behind the sites, handed to mods/gates (which knows where the
-- sites are) as a player comes back into the sandbox:
--   keys:reward { player, list = "room d first site;..." }
core.event.define("keys:reward", { fields = { player = "number", list = "string" }, cancellable = false })
if HUB then
    local seen: { [number]: boolean } = {}
    core.event.on("core:tick", function(_)
        local now: { [number]: boolean } = {}
        for _, p in core.players() do
            now[p] = true
            if not seen[p] then
                local pending = core.shared_storage_get("reward:" .. who(p))
                if pending ~= "" then
                    core.shared_storage_set("reward:" .. who(p), "")
                    core.event.emit("keys:reward", { player = p, list = pending })
                end
            end
        end
        seen = now
    end)
end

-- Who has beaten l'Ospite (the lab's keys:ending, kept as "ending:who"), told
-- as each comes into the sandbox, so its mods can reward it (mods/rewards):
--   keys:ended { player }
-- The flag is this mod's own storage, which other mods cannot read.
core.event.define("keys:ended", { fields = { player = "number" }, cancellable = false })
if HUB then
    local seen: { [number]: boolean } = {}
    core.event.on("core:tick", function(_)
        local now: { [number]: boolean } = {}
        for _, p in core.players() do
            now[p] = true
            if not seen[p] and core.shared_storage_get("ending:" .. who(p)) == "1" then
                core.event.emit("keys:ended", { player = p })
            end
        end
        seen = now
    end)
end

-- The opening, once per player for every room: the first time they are in the
-- sandbox, a few seconds after (the world drawn first). And a line the first
-- time they come into each themed world.
local HERE = core.room()
if HUB or FIRST[HERE] then
    local since: { [number]: number } = {}
    core.event.on("core:tick", function(ev)
        local now: { [number]: number } = {}
        for _, p in core.players() do
            local before = since[p] or 0
            local t = before + ev.dt
            now[p] = t
            if before < 3 and t >= 3 then
                local key = (if HUB then "woke:" else `first:{HERE}:`) .. who(p)
                if core.shared_storage_get(key) == "" then
                    core.shared_storage_set(key, "1")
                    if HUB then
                        core.notice(p, WAKE_LINE)
                    else
                        core.notice(p, FIRST[HERE])
                    end
                end
            end
        end
        since = now
    end)
end

-- The opening page, kept in a question mark of cubes hanging beside the spawn
-- (core.show_item: gold, bobbing, turning). Whoever walks into it reads the
-- whole page; once more only after stepping out of it. Shown again every
-- start, as a pedestal's item is: core.show_item is not saved.
if HUB then
    local at: { number }? = nil
    local inside: { [number]: boolean } = {}
    core.event.on("core:tick", function(_)
        if at == nil then
            local sx, sy, sz = core.world_spawn()
            if sx == nil then return end
            -- Two nodes ahead and two to the left of where a player stands up
            -- (facing the first gate, -z), at eye height: seen on waking over
            -- what stands on the ground, off the walk in, walked under.
            local q = { math.floor(sx :: number) - 2, math.floor(sy :: number) + 1, math.floor(sz :: number) - 2 }
            if not core.show_item(q[1], q[2], q[3], core.item_id("keys:question")) then return end
            at = q
            core.log(`keys: the opening page waits at {q[1]} {q[2]} {q[3]}`)
        end
        local q = at :: { number }
        local now: { [number]: boolean } = {}
        for _, p in core.players() do
            local x, y, z = core.player_pos(p)
            if x == nil then continue end
            local by = (x - q[1] - 0.5) ^ 2 + ((z :: number) - q[3] - 0.5) ^ 2 < 0.8 * 0.8
                and (y :: number) > q[2] - 2 and (y :: number) < q[2] + 1
            if by then
                now[p] = true
                if not inside[p] then show_pages(p, "Il risveglio", { { "", WAKE }, { "", WAKE_OTHERS } }) end
            end
        end
        inside = now
    end)
end

-- /story: an admin sets how far a player has got, without playing it. Only a
-- player in this room can be named: their progress is kept under their key.
core.command("story", "NAME [keys all|WORLD...|ending|clear] -- a player's story progress: see it or set it", "admin")
core.event.on("core:command", function(ev)
    if ev.name ~= "story" then return end
    local w = {}
    for word in string.gmatch(ev.args, "%S+") do table.insert(w, word) end
    local usage = "Usage: /story NAME [keys all|WORLD...|ending|clear]"
    local p: number? = nil
    for _, q in core.players() do
        if core.player_name(q) == w[1] then p = q end
    end
    if p == nil then
        core.chat(ev.player, if w[1] then `{w[1]} is not in this world` else usage)
        return
    end
    local id = who(p)
    local got: { [string]: boolean } = {}
    for k in string.gmatch(core.shared_storage_get("got:" .. id), "[^,]+") do got[k] = true end
    local what = string.lower(w[2] or "")
    local wanted: { string } = {}
    if what == "ending" or (what == "keys" and w[3] == "all") then
        wanted = WORLDS
    elseif what == "keys" then
        for i = 3, #w do
            if TITLE[w[i]] == nil then
                core.chat(ev.player, `No such key: {w[i]}. Keys: {table.concat(WORLDS, " ")}`)
                return
            end
            table.insert(wanted, w[i])
        end
    end
    if what == "clear" then
        for _, k in WORLDS do core.take_item(p, item_of(k), core.bag_count(p, item_of(k))) end
        got = {}
        core.shared_storage_set("ending:" .. id, "")
        core.shared_storage_set("woke:" .. id, "")
        for _, k in WORLDS do core.shared_storage_set(`first:{k}:` .. id, "") end
    elseif what ~= "" and #wanted == 0 then
        core.chat(ev.player, usage)
        return
    end
    for _, k in wanted do
        got[k] = true
        if core.bag_count(p, item_of(k)) == 0 then core.give_item(p, item_of(k), 1) end
    end
    if what ~= "" then
        local list = {}
        for _, k in WORLDS do if got[k] then table.insert(list, k) end end
        core.shared_storage_set("got:" .. id, table.concat(list, ","))
    end
    if what == "ending" then
        core.shared_storage_set("ending:" .. id, "1")
        if HUB then core.event.emit("keys:ended", { player = p }) end   -- the sandbox's rewards, now
    end
    local n = 0
    for _, k in WORLDS do if got[k] then n += 1 end end
    core.chat(ev.player, `{w[1]}: {n}/7 keys, l'Ospite beaten: ` .. (if core.shared_storage_get("ending:" .. id) == "1" then "yes" else "no"))
end)

-- ==================================================================== sandbox

local LAB = -1
for k = 0, 7 do
    if core.portal_room(k) == "laboratorio" then LAB = k end
end
if LAB < 0 then return end

-- Seven of these stood before the laboratory until its locks were inside it:
-- taken away (below) from the worlds that still have them.
local PEDESTAL = core.register_node("keys:pedestal", 70, 72, 78, true, 3, "", 0, 0, "stone")
core.register_node("keys:frame", 38, 40, 46, true, 0, "", 0, 0, "stone")
core.node_box(PEDESTAL, 0.15, 0, 0.15, 0.85, 0.9, 0.85)

local function record(player: number): { [string]: boolean }
    -- Read each time and not kept: the keys seen are kept once for every
    -- room (core.shared_storage_*), and a copy here would write back over
    -- the key taken in another world.
    local got = {}
    for w in string.gmatch(core.shared_storage_get("got:" .. who(player)), "[^,]+") do got[w] = true end
    return got
end

local function count(got: { [string]: boolean }): number
    local n = 0
    for _, w in WORLDS do if got[w] then n += 1 end end
    return n
end

-- A key seen in a bag is kept for good; all seven the first time is said.
local function update(player: number)
    local got = record(player)
    local before = count(got)
    local new = false
    for _, w in held(player) do
        if not got[w] then
            got[w] = true
            new = true
        end
    end
    if not new then return end
    local list = {}
    for _, w in WORLDS do if got[w] then table.insert(list, w) end end
    core.shared_storage_set("got:" .. who(player), table.concat(list, ","))
    local n = count(got)
    if n == 7 and before < 7 then
        core.notice(player, "Le sette chiavi vibrano insieme. Il portale del laboratorio si e' acceso.")
    elseif n > before then
        core.notice(player, `Da qualche parte scatta una serratura: {n} chiavi su 7.`)
    end
end

-- The front (games/front) and the assault (games/assault) open once l'Ospite
-- is beaten. FRONT_OPEN keeps both open to everybody while they are tested;
-- false is the game as it ships.
local FRONT_OPEN = false
local FRONT, ASSAULT = -1, -1
for k = 0, 19 do
    if core.portal_room(k) == "front" then FRONT = k end
    if core.portal_room(k) == "assalto" then ASSAULT = k end
end

-- The lock. A body within reach of the opening without all seven is put back
-- out in front of it, facing it; told at most every three seconds.
local told: { [number]: number } = {}
local swept = false
local function sweep(ox: number, oy: number, oz: number)
    local x0, y0, z0 = math.floor(ox), math.floor(oy), math.floor(oz)
    if core.get_block(x0, y0, z0) == nil or core.get_block(x0 + 5, y0, z0) == nil then return end   -- not in memory yet
    swept = true
    for x = x0 - 1, x0 + 6 do
        for z = z0 - 4, z0 + 4 do
            for y = y0 - 3, y0 + 3 do
                if core.get_block(x, y, z) == PEDESTAL then core.set_block(x, y, z, 0) end
            end
        end
    end
end
local clock = 0
local since = 0
core.event.on("core:tick", function(ev)
    clock += ev.dt
    since += ev.dt
    local scan = since >= 1
    if scan then since = 0 end
    local ox, oy, oz = core.get_portal(LAB, 0), core.get_portal(LAB, 1), core.get_portal(LAB, 2)
    if scan and not swept then sweep(ox, oy, oz) end
    for _, p in core.players() do
        if scan then update(p) end
        for _, a in ARCHES do core.portal_seal(p, a.k, not (ALL_OPEN or record(p)[a.room])) end
        for _, k in { FRONT, ASSAULT } do
            if k >= 0 then
                core.portal_seal(p, k, not (FRONT_OPEN or ALL_OPEN) and core.shared_storage_get("ending:" .. who(p)) ~= "1")
            end
        end
        local x, y, z = core.player_pos(p)
        if x == nil then continue end
        if math.abs(x - ox) < 2.6 and math.abs(z - oz) < 1.6 and math.abs(y - oy) < 3
            and count(record(p)) < 7 and not ALL_OPEN then
            -- The gate faces +x (mods/gates turns every opening past the first that way).
            core.player_place(p, ox + 4, y, z, -1, 0, 0)
            if (told[p] or -10) + 3 < clock then
                told[p] = clock
                core.notice(p, `Il portale e' spento. Servono le sette chiavi: ne hai portate {count(record(p))}.`)
            end
        end
    end
end)
