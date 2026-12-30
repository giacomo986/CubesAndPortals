--!strict
-- /evento: to any of the story's newest events from any world, and it begins. It sends the player to that world, puts them
-- before it, and does what has to be done to find it (a barrel broken, a heap dug) if they do not within a few seconds. With no
-- word, a panel with a button for each. For an admin: it is for looking at them, and what is seen counts as seen.
--
-- An event of another mod's is asked of it with miccia:shows (the laboratory, the breach, the wedding, the add-on's first
-- meeting); how a hidden meeting is found, with miccia:opens (the barrel, the heap) or the play's own `opens`.
-- Across worlds what was asked for is kept for the player who goes, and read by the world they come out in.
local C = require("./conto")
local S = require("./scena")
local T = require("./talk")
local B = require("./bracciale")
local ROOM = core.room()

core.event.define("miccia:shows", { fields = { player = "number", what = "string", n = "number" }, cancellable = false })
core.event.define("miccia:opens", { fields = { player = "number" }, cancellable = false })
core.event.define("miccia:alone", { fields = { player = "number" }, cancellable = false })

-- `most`: it takes a number, up to that. `also`: another name for it. `how`: said as they come before it.
type Event = { key: string, room: string, name: string, meeting: boolean?, most: number?, also: string?, how: string? }
local COME = "Avvicinati a loro, o aspetta: tra poco comincia da sé."
local LISTS: { { title: string, list: { Event } } } = {
    { title = "Pepe e Bruno", list = {
        { key = "incontro", room = "sandbox", name = "Il primo incontro" },
        { key = "inferno", room = "inferno", name = "Il ponte dell'Inferno", meeting = true, how = COME },
        { key = "wasteland", room = "wasteland", name = "Il distributore", meeting = true, how = COME },
        { key = "valle", room = "front", also = "front", name = "Il pozzo tra due eserciti", meeting = true, how = COME },
        { key = "arena", room = "arena", name = "Il ripostiglio", meeting = true, how = "Bussano dal ripostiglio. Apri tu la porta, o aspetta." },
        { key = "parkour", room = "parkour", name = "La caduta infinita", meeting = true, how = "Cadono tra due portali. Lancia tu la corda, o aspetta." },
        { key = "isole", room = "skies", also = "skies", name = "L'isola senza ponti", meeting = true, how = COME },
        { key = "landa", room = "arpg", also = "arpg", name = "La botte", meeting = true, how = "Sono nella botte. Rompila tu, o aspetta." },
        { key = "cimitero", room = "cimitero", name = "Il tumulo", meeting = true, how = "Sono sotto il tumulo. Scava tu, o aspetta." },
        { key = "pista", room = "pista", name = "Il giro al contrario", meeting = true, how = COME },
        { key = "camere", room = "chambers", also = "chambers", name = "La stanza senza porta", meeting = true, how = COME },
        { key = "secca", room = "secca", name = "La voce nella nebbia", meeting = true, how = "Una voce non mente, ed è a poppa. Vai a vedere, o aspetta." },
        { key = "backrooms", room = "backrooms", name = "La casa con la luce accesa", meeting = true, how = COME },
        { key = "laboratorio", room = "laboratorio", name = "Il muro del laboratorio" },
        { key = "cripta", room = "soglia", name = "La cripta" },
    } },
    { title = "Il finale", list = {
        { key = "piega", room = "soglia", most = 4, name = "La Piega" },
        { key = "crepa", room = "soglia", name = "La crepa" },
        { key = "leva", room = "soglia", name = "La leva" },
        { key = "nozze", room = "sandbox", name = "Le nozze" },
        { key = "cento", room = "sandbox", name = "La prova numero cento" },
        { key = "casa", room = "sandbox", name = "La casa" },
        { key = "dopo", room = "sandbox", name = "La prova dopo la cento" },
    } },
    { title = "Le grandi mosse", list = {
        { key = "mossa", room = "soglia", most = 7, name = "La mossa degli alleati" },
    } },
}
-- Its buttons, where one event is more than one of them.
local PARTS: { [string]: { string } } = {
    piega = { "La Piega, primo lato", "La Piega, secondo lato", "La Piega, terzo lato", "La Piega, l'ultimo" },
    mossa = { "L'urlo di Vela", "La bomba grande", "I morti di Lisandra", "Tobia nel nocciolo", "Dado è tratto", "La tregua", "L'occhio del ciclone" },
}
local function find(word: string): Event?
    for _, l in LISTS do for _, e in l.list do if e.key == word or e.also == word then return e end end end
    return nil
end

local WAIT, OPENS, GOES, GIVES_UP = 40, 170, 70, 60 * 20      -- ticks: before anything, once they are in that world; to find it by themselves; more, before they are simply found; and it is not here
local now = 0
local E = {}
E.cento = nil :: ((number, string) -> ())?       -- in the sandbox (init.luau)

-- What a player going to another world asked for: "inferno 1".
local function slot(p: number): string return string.sub("va:" .. C.key(p), 1, 64) end
type Watch = { e: Event, since: number, asked: number, seen: number, opened: boolean }
local watch: { [number]: Watch } = {}
local coming: { [number]: { e: Event, n: number, at: number } } = {}
local sent: { [number]: number } = {}
local here: { [number]: boolean } = {}

local function begins(p: number, e: Event, n: number)
    core.log(`miccia: /evento {e.key} {n} for {core.player_name(p)}`)
    watch[p] = nil
    if T.of(p) then T.stop(p) end                               -- whatever they were being told
    if e.key ~= "incontro" then core.event.emit("miccia:alone", { player = p }) end
    core.heal(p, 100)
    if e.meeting then
        watch[p] = { e = e, since = now, asked = 0, seen = 0, opened = false }
    elseif (e.key == "cento" or e.key == "dopo") and E.cento then
        S.again(p)
        E.cento(p, if e.key == "cento" then "end" else "next")
        watch[p] = { e = e, since = now, asked = 0, seen = 0, opened = false }
        core.notice(p, "Arrivano tra poco, qui vicino.")
    elseif e.key == "casa" then
        B.gives(p)
        B.opens(p)
    else
        core.event.emit("miccia:shows", { player = p, what = e.key, n = n })
    end
end
function E.starts(p: number, e: Event, n: number)
    if e.key == "incontro" and not C.there("sandbox") then
        core.notice(p, "Il primo incontro è un add-on, e qui non c'è.")
    elseif ROOM == e.room then
        begins(p, e, n)
    elseif core.room_send(p, e.room) then
        core.shared_storage_set(slot(p), `{e.key} {n}`)
        sent[p] = now
        watch[p] = nil
    else
        core.notice(p, "Da qui quel mondo non si raggiunge.")
    end
end

-- One of the meetings, for whoever is brought to it.
local function step(p: number, w: Watch)
    if T.of(p) then                                             -- it has begun
        watch[p] = nil
        core.log(`miccia: /evento {w.e.key}: begun after {(now - w.since) // 20} s`)
        return
    end
    local state = S.near(p)
    if state == nil then
        if now - w.since > GIVES_UP then
            watch[p] = nil
            core.log(`miccia: /evento {w.e.key}: they never came`)
            core.notice(p, "Qui adesso non possono venire. Riprova tra poco.")
        elseif w.e.meeting and now >= w.asked then
            w.asked = now + 100
            S.again(p)
            S.brings(p)
            core.event.emit("miccia:where", { player = p })
        end
    elseif state == "hidden" or state == "here" then
        S.calms(p)
        if w.seen == 0 then
            w.seen = now
            S.brings(p, true)
            S.meets(p)
            if w.e.how then core.notice(p, w.e.how) end
        elseif now - w.seen > OPENS and not w.opened then
            w.opened = true
            S.closer(p)
            S.opens(p)
            core.event.emit("miccia:opens", { player = p })
        elseif w.opened and now - w.seen > OPENS + GOES then
            S.closer(p)
            S.go(p)
        end
    end
end
function E.tick()
    now += 1
    if now % 10 ~= 0 then return end
    local still: { [number]: boolean } = {}
    for _, p in core.players() do
        still[p] = true
        if not here[p] then
            local word, n = string.match(core.shared_storage_get(slot(p)), "^(%S+) (%d+)$")
            local e = if word then find(word) else nil
            if word then core.shared_storage_set(slot(p), "") end
            if e and e.room == ROOM then coming[p] = { e = e, n = tonumber(n) or 1, at = now + WAIT } end
        end
        local c = coming[p]
        if c and now >= c.at and core.player_pos(p) then
            coming[p] = nil
            begins(p, c.e, c.n)
        end
        -- They never left: not to be found there another day.
        if sent[p] and now - sent[p] > 60 * 20 then
            sent[p] = nil
            core.shared_storage_set(slot(p), "")
        end
    end
    here = still
    for p in sent do if not still[p] then sent[p] = nil end end
    for p in coming do if not still[p] then coming[p] = nil end end
    for p, w in table.clone(watch) do if still[p] then step(p, w) else watch[p] = nil end end
end

-- ------------------------------------------------ all of them, on the screen
local PANEL = "miccia:eventi"
local WIDE, ROW = 9.4, 0.98
local function shows(p: number)
    local name = PANEL .. p
    core.ui_define(name, 1 + WIDE * 3, 18.6)
    core.ui_label(name, 0.5, 0.4, "Gli eventi nuovi: scegli dove andare")
    for col, l in LISTS do
        local x, y = 0.6 + (col - 1) * WIDE, 1.5
        core.ui_label(name, x, y, l.title)
        for _, e in l.list do
            local parts = PARTS[e.key] or { e.name }
            for n, text in parts do
                y += ROW
                core.ui_button(name, `{e.key} {n}`, x, y, WIDE - 0.6, ROW - 0.1, text)
            end
        end
    end
    core.ui_button(name, "torna", 0.6 + WIDE, 17.3, WIDE - 0.6, 0.95, "Torna al sandbox")
    core.ui_button(name, "chiudi", 0.6 + WIDE * 2, 17.3, WIDE - 0.6, 0.95, "Chiudi")
    core.ui_show(name, true, p)
end
local function runs(p: number, word: string, n: number)
    local e = find(word)
    if e then
        if e.most and (n < 1 or n > e.most) then core.chat(p, `/evento {e.key} 1-{e.most}`) return end
        E.starts(p, e, n)
    elseif word == "torna" then
        if ROOM ~= "sandbox" then core.room_send(p, "") end
    elseif word == "" then
        shows(p)
    else
        local names = {}
        for _, l in LISTS do for _, q in l.list do table.insert(names, if q.most then `{q.key} 1-{q.most}` else q.key) end end
        core.chat(p, "/evento " .. table.concat(names, " | ") .. " | torna")
    end
end
core.event.on("core:ui_click", function(ev)
    if string.sub(ev.panel, 1, #PANEL) ~= PANEL then return end
    core.ui_show(ev.panel, false, ev.player)
    if not core.has_perm(ev.player, "admin") then return end
    local word, n = string.match(ev.id, "^(%l+) ?(%d*)$")
    if word and word ~= "chiudi" then runs(ev.player, word, tonumber(n) or 1) end
end)
core.command("evento", "[NAME [N]] -- the story's newest events, live: sends you there and it begins; with no name, all of them to choose from", "admin")
core.event.on("core:command", function(ev)
    if ev.name ~= "evento" then return end
    local word, n = string.match(string.lower(ev.args), "^%s*(%S*)%s*(%d*)")
    runs(ev.player, word or "", tonumber(n) or 1)
end)
return E
