--!strict
-- The mechanic of the overturned plane, the caravan's four and the first
-- mission, "La lista dei passeggeri" (docs/SPOSI_E_ORCO.it.md, as
-- docs/SPOSI_REGOLE.it.md corrects it): in the bus half under a dune is the
-- list of who travelled on it; in four wrecks along the road sit four who set
-- out and never came, spoilt for good by the fracture, each saying one thing
-- over and over. What is said and what is on the list say who is who: called
-- by the right name one stands up as what it is, and has to be put an end to.
-- The wrong one calls the raiders. The last one done, the mechanic has a buggy
-- ready, and what it is for (inseguimento.luau).
--
-- (The names of the files and of what is kept still say "invitato": worlds
-- already begun have them.)
--
-- A soul eliminated here counts as one brought back in the cemetery (`anime`).
local A = require("./conta")
local L = require("./layout")
local T = require("./talk")
local F = require("./faces")
local W = require("./banda")
local frusta = require("./frusta")
local meetings = require("./incontri")
local buggy = require("./buggy")
local eater = require("./divoratore")
local chase = require("./inseguimento")
local pesa = require("./pesa")
local race = require("./gara")
local signs = require("./segni")
type Steps = { T.Step }

type Guest = { kind: string, name: string, line: string, voice: string, last: string }
local GUESTS: { Guest } = {
    { kind = "invitato_zio", name = "Ezio, l'autista", voice = "man", line = "Siamo in ritardo? Il traffico. Il traffico. Il traffico.",
      last = "Ezio... Sì. Il traffico. Scendo. SCENDO." },
    { kind = "invitato_cugina", name = "Mirella", voice = "woman", line = "C'è carne in questo? C'è carne? No, grazie. C'è carne in questo?",
      last = "Mirella. Sono sulla lista? Allora mangio." },
    { kind = "invitato_testimone", name = "Dario", voice = "man", line = "L'ho scordato. Era in tasca. Quale tasca. L'ho scordato. Era in tasca.",
      last = "Dario. Dario scorda tutto. DARIO HA SCORDATO LA STRADA." },
    { kind = "invitato_parroco", name = "Fausto, il radiofonista", voice = "man", line = "Qualcuno mi sente? Passo. Qualcuno mi sente? Passo. Passo.",
      last = "Fausto. Era ora che qualcuno rispondesse. Passo e chiudo." },
}
local LIST = {
    "La lista dei passeggeri. Quattro nomi non hanno la spunta:",
    "Ezio, autista: arriva tardi, come sempre. Mirella, posto 5: in viaggio niente carne.",
    "Dario, posto 7: ricontrollargli le tasche a ogni fermata. Fausto, radio: chiamare su tutte le frequenze.",
}

core.register_item("wasteland:chiave", 1, "", 0, 1.0, "", 5, "", 0, 0)
core.register_model("wasteland:chiave_held", "chiave_held.gltf")
core.register_item("wasteland:lista_invitati", 1)            -- as it was called: bags of worlds already begun
core.register_item("wasteland:lista_passeggeri", 1)
core.register_item("wasteland:fede", 1)
core.register_model("wasteland:lista_invitati_held", "lista_held.gltf")
core.register_model("wasteland:lista_passeggeri_held", "lista_held.gltf")
core.register_model("wasteland:fede_held", "fede_held.gltf")
core.register_mob("wasteland:meccanico", core.register_model("wasteland:meccanico", "meccanico.gltf"), 20, 2.5, "worker", 0, 1, 1)
for i, g in GUESTS do
    -- Another kind for each once it stands: slower the stout one, quicker the cousin.
    core.register_mob("wasteland:" .. g.kind, core.register_model("wasteland:" .. g.kind, g.kind .. ".gltf"), 46,
                      ({ 2.6, 3.9, 3.3, 2.9 })[i], "worker", ({ 6, 4, 4, 5 })[i], 1.8, ({ 1.6, 0.9, 1.1, 1.3 })[i])
end

-- Who hears a guest called by the wrong name: two, and that is all.
for i = 1, 4 do A.meets("nomi" .. i, { { 0, "moltiplicato", "moltiplicato" } }) end

return function(B: { [string]: number }, predoni: any)
    local G = L.G

    local function key(p: number): string
        local k = string.gsub(core.player_key(p), ":", "")
        return "rottami:" .. string.sub(if k ~= "" then k else core.player_name(p), 1, 48)
    end
    local function scrap(p: number): number return tonumber(core.storage_get(key(p))) or 0 end
    local function pay(p: number, n: number): boolean
        local left = scrap(p) + n
        if left < 0 then return false end
        core.storage_set(key(p), tostring(left))
        core.net.send(p, "rottami\t" .. left)
        return true
    end
    local function beaten(p: number, x: number, y: number, z: number)
        pay(p, 4)
        core.net.send(0, string.format("ferro\t%.2f\t%.2f\t%.2f", x, y, z))
    end
    predoni.on_beaten(beaten)
    W.beaten, W.scrap, W.floor = beaten, pay, predoni.floor_near

    local function gone(i: number): boolean return core.storage_get("invitato:" .. i) == "1" end
    local function count(): number
        local n = 0
        for i = 1, 4 do if gone(i) then n += 1 end end
        return n
    end
    local function has_list(): boolean return core.storage_get("lista") == "1" end

    local function actor(id: number, name: string, colour: string, voice: string, beat: number, up: number): T.Actor
        return { id = id, name = name, colour = colour, voice = voice, beat = beat, up = up, face = F.new(id) }
    end

    -- ---------------------------------------------------------- the guests
    type Body = { id: number, x: number, z: number, awake: number?, towed: boolean?, mumbles: number, cry: number }
    local bodies: { Body } = {}
    for i, w in L.WRECKS do bodies[i] = { id = 0, x = w.at.x - 2.5, z = w.at.z + 0.5, mumbles = i, cry = 0 } end

    local function wake(i: number, p: number)
        local b = bodies[i]
        b.awake = p
        core.mob_undying(b.id, false)
        predoni.arms(b.id, i)
        core.mob_hunt(b.id, p)
        local id = b.id
        if predoni.chained(i) then frusta.bears(id, 4, function() return if b.id == id then b.awake else nil, b.id == id and not b.towed end) end
        local x, y, z = core.mob_pos(b.id)
        if x then
            core.play_sound("wasteland:urlo", x, y + 1.5, z)
            core.net.send(0, string.format("olio\t%.2f\t%.2f\t%.2f", x, y, z))
        end
    end

    local function talk_to(p: number, i: number)
        local g, b = GUESTS[i], bodies[i]
        local a = { ospite = actor(b.id, "Un disperso", "196,170,150", `wasteland:mormorio_{g.voice}`, 20, 1.5) }
        if not has_list() then
            return T.start(p, a, { { who = "ospite", say = g.line } }, function(s: T.Scene)
                for _, q in T.with(s) do core.notice(q, "Non ti vede nemmeno. Forse, chiamato per nome... Da qualche parte ci sarà una lista dei passeggeri.") end
            end)
        end
        local answers = {}
        for k, other in GUESTS do
            table.insert(answers, { other.name .. "?", if k == i then { { who = "ospite", say = g.last, run = nil } } else {
                { who = "ospite", say = g.line },
                { run = function()
                    local x, y, z = core.player_pos(p)
                    local m = A.next("nomi" .. i, 0)
                    if m == nil or x == nil then
                        core.notice(p, "Il nome sbagliato. Lui non si muove, e sulla strada non c'è più nessuno che senta.")
                        return
                    end
                    core.notice(p, "Il nome sbagliato. Lui non si muove, ma qualcuno sulla strada ha sentito.")
                    local at = z + 10
                    A.brings(m, function()
                        at += 2
                        return predoni.come(x + 14, y, at, nil) ~= 0
                    end)
                end } } })
        end
        local right = answers[i][2] :: Steps
        table.insert(right, { run = function() wake(i, p) end })
        T.start(p, a, { { who = "ospite", say = g.line }, { ask = answers } }, function() end)
    end

    table.insert(W.prey, function(offer)
        for i, b in bodies do
            if b.id == 0 or b.awake == nil or b.towed then continue end
            offer(b.id, 1.1, function(p: number)
                b.towed = true
                return predoni.towed(b.id, function(left: number)
                    b.towed, b.awake = nil, p
                    predoni.arms(b.id, i)
                    core.mob_hunt(b.id, p)
                    core.mob_hurt(b.id, math.max(1, (core.mob_life(b.id) or 1) - left), 0, 0)
                end, function() end)
            end)
        end
    end)
    local function guests_move(dt: number)
        for i, b in bodies do
            if gone(i) then continue end
            if b.id == 0 then
                for _, p in core.players() do
                    local px, _, pz = core.player_pos(p)
                    if px and (px - b.x) ^ 2 + (pz - b.z) ^ 2 < 60 * 60 then
                        local h = predoni.floor_near(b.x, G + 1, b.z)
                        if h then
                            b.id = core.spawn_mob("wasteland:" .. GUESTS[i].kind, b.x, h, b.z)
                            if b.id ~= 0 then core.mob_undying(b.id) end
                            b.awake = nil
                        end
                        break
                    end
                end
                continue
            end
            local x, y, z = core.mob_pos(b.id)
            if b.awake then
                local p = b.awake :: number
                if x == nil or core.mob_life(b.id) == nil then        -- put an end to
                    b.id, b.awake, b.towed = 0, nil, nil
                    core.storage_set("invitato:" .. i, "1")
                    if i == 3 then core.storage_set("dario", "1") end     -- no ring from him: tobia.luau
                    core.storage_set("anime", tostring((tonumber(core.storage_get("anime")) or 0) + 1))
                    if core.player_pos(p) then
                        pay(p, 8)
                        local n = count()
                        core.notice(p, if n < 4 then `{GUESTS[i].name} non aspetta più nessuno. Spuntati dalla lista: {n} su 4.`
                            else "Lista completa. Nessuno chiama più. Il Meccanico batte su qualcosa di grosso: torna da lui.")
                    end
                    continue
                end
                if b.towed then continue end
                local px, _, pz = core.player_pos(p)
                if px == nil or (px - x) ^ 2 + (pz - z) ^ 2 > 55 * 55 then     -- lost: back to its seat, whole
                    core.mob_remove(b.id)
                    b.id, b.awake = 0, nil
                end
                b.cry -= dt
                if b.cry <= 0 then
                    b.cry = 3 + math.random() * 3
                    core.play_sound(`wasteland:mormorio_{GUESTS[i].voice}`, x, y + 1.5, z)
                end
                continue
            end
            if x == nil then
                b.id = 0
                continue
            end
            if (x - b.x) ^ 2 + (z - b.z) ^ 2 > 1 then core.mob_goto(b.id, b.x // 1, y // 1, b.z // 1) end
            b.mumbles -= dt
            if b.mumbles <= 0 then
                b.mumbles = 5 + math.random() * 4
                core.play_sound(`wasteland:mormorio_{GUESTS[i].voice}`, x, y + 1.5, z)
            end
        end
    end

    -- ---------------------------------------------------------- the mechanic
    local mec = 0
    local met: { [number]: boolean } = {}
    local function meccanico_talk(p: number)
        local a = { meccanico = actor(mec, "Il Meccanico", "255,190,110", "wasteland:meccanico_say", 20, 1.5) }
        local function shop(): Steps
            local function sells(price: number, fn: () -> ()): () -> ()
                return function()
                    if pay(p, -price) then fn() else core.notice(p, `Ti servono {price} rottami. Ne hai {scrap(p)}.`) end
                end
            end
            return { { who = "meccanico", say = `Rottami per rottami. Ne hai {scrap(p)}, li sento suonare.` },
                { ask = {
                    { "Rattoppami (10 rottami)", { { run = sells(10, function() core.heal(p, 100); core.notice(p, "Nastro, colla e fiducia. Come nuovo.") end) } } },
                    { "Una chiave inglese (6 rottami)", { { run = sells(6, function() core.give_item(p, "wasteland:chiave", 1) end) } } },
                    { "Niente, grazie.", {} },
                } } }
        end
        local n = count()
        local steps: Steps
        if not met[p] and n == 0 then
            steps = {
                { who = "meccanico", say = "Non è caduto. È atterrato al contrario. C'è una differenza, e la differenza sono io." },
                { who = "meccanico", say = "Se cerchi la strada è quella. Se cerchi dove porta, mettiti in fila: qui non è mai arrivato nessuno." },
                { ask = {
                    { "Chi ci è passato?", {
                        { who = "meccanico", say = "Una carovana. Un autobus, sette macchine, uno col giradischi. Venivano da una strada che qui non c'è mai stata." },
                        { who = "meccanico", say = "Uno di loro gira ancora. Tobia. Elegante, pallido, su un coso lungo così. Se lo tocchi ride, e quando ride qualcuno muore. Di solito lui." } } },
                    { "Chi c'è qui intorno?", {
                        { who = "meccanico", say = "I Moltiplicati. Erano uno, un tizio con la strada sbagliata. Adesso sono un quartiere. Vivi, però: se scappano, lasciali scappare." },
                        { who = "meccanico", say = "E gli altri. Quelli seduti nei rottami. Parlano, ma dentro non c'è più nessuno da salvare. Quelli vanno spenti." } } },
                } },
                { who = "meccanico", say = "C'è un autobus mezzo sepolto, più avanti. Dentro deve esserci la lista dei passeggeri. Chiamali per nome, e finisci quello che la crepa ha cominciato." },
                { who = "meccanico", say = "Tieni questa. Stringe, allenta, e se serve convince.", run = function(s: T.Scene)
                    for _, q in T.with(s) do
                        if not met[q] then core.give_item(q, "wasteland:chiave", 1) end
                        met[q] = true
                    end
                end },
            }
        elseif n < 4 then
            steps = { { who = "meccanico", say = if not has_list() then "L'autobus rosso e bianco, a sinistra della strada. Se ci sbatti contro l'hai trovato."
                else `Hai la lista e {n} nomi spuntati. Ascolta cosa ripetono: sono rimasti incastrati lì.` },
                { ask = { { "Cosa vendi?", shop() }, { "Vado.", {} } } } }
        elseif not buggy.given() then
            steps = {
                { who = "meccanico", say = "Quattro di meno. Non ti faccio i complimenti, ma stasera il vento parla più piano." },
                { who = "meccanico", say = "Resta quello che ride. Tobia. Non si batte: ogni colpo ne aggiunge uno, e a te toglie la pazienza. Però si aggancia." },
                { who = "meccanico", say = "Il suo carrozzone ha tre anelli rossi: uno dietro, uno a sinistra, uno a destra. Tre arpioni, e lo trascini dove vuoi. Io lo porterei alla chiesetta: quattro muri, una porta." },
                { who = "meccanico", say = "Quel buggy l'ho fatto con un aereo, due carriole e un'idea. Trattalo male: è abituato.", run = function(s: T.Scene)
                    buggy.gives()
                    for _, q in T.with(s) do
                        buggy.to_yard(q)
                        core.notice(q, "Il buggy è nel cortile. Clic sinistro lancia l'arpione, Maiusc dà gas. Chi resta agganciato lo trascini. Tobia sta oltre la chiesetta, dove la strada si allarga.")
                    end
                end },
            }
        else
            steps = {
                { who = "meccanico", say = if chase.caught() then "L'hai portato giù con il mio buggy? Intero? Il buggy, dico." else "Se ti si rovescia, dagli un calcio. Se non parte, un altro. Lui è oltre la chiesetta, dove la strada si allarga." },
                { ask = { { "Cosa vendi?", shop() }, { "Grazie.", {} } } },
            }
        end
        T.start(p, a, steps, function() end)
    end

    local worked = -1
    local function meccanico_moves()
        local hx, hz = L.MECCANICO.x + 0.5, L.MECCANICO.z + 0.5
        local x, _, z = nil, 0, 0
        if mec ~= 0 then x, _, z = core.mob_pos(mec) end
        if x == nil then
            mec = 0
            for _, p in core.players() do
                local px, _, pz = core.player_pos(p)
                if px and (px - hx) ^ 2 + (pz - hz) ^ 2 < 70 * 70 then
                    mec = core.spawn_mob("wasteland:meccanico", hx, G + 1, hz - 4)
                    if mec ~= 0 then core.mob_undying(mec) end
                    worked = -1
                    break
                end
            end
            return
        end
        if (x - hx) ^ 2 + (z - hz + 4) ^ 2 > 1 then
            core.mob_goto(mec, hx // 1, G + 1, (hz - 4) // 1)
            return
        end
        local near: number? = nil
        for _, p in core.players() do
            local px, _, pz = core.player_pos(p)
            if px and (px - x) ^ 2 + (pz - z) ^ 2 < 36 then near = p end
        end
        local w = if near then 1 else 0
        if w ~= worked then
            worked = w
            core.mob_act(mec, if near then "" else "chop", "wasteland:chiave")
        end
        if near == nil then
            core.mob_face(mec, L.PLACES.plane.x - 13, L.PLACES.plane.z - 9)
        elseif T.of(near) == nil then
            local px, _, pz = core.player_pos(near)
            if px then core.mob_face(mec, px, pz :: number) end
        end
    end

    signs.over(function() return mec end, 1.85, function(p: number): signs.Sign
        local n = count()
        if n == 4 then return if buggy.given() then nil else "next" end
        return if n == 0 and not has_list() and not met[p] then "new" else nil
    end)
    for i, b in bodies do
        signs.over(function() return b.id end, 1.9, function(): signs.Sign return if has_list() and b.awake == nil and not gone(i) then "next" else nil end)
    end
    core.event.on("core:used_mob", function(ev)
        local p, id = ev.player :: number, ev.target :: number
        if T.of(p) then return end
        for _, fn in W.used do if fn(p, id) then return end end
        if id == mec then return meccanico_talk(p) end
        for i, b in bodies do if b.id == id and b.awake == nil and not gone(i) then return talk_to(p, i) end end
    end)
    core.event.on("core:used", function(ev)
        if ev.id ~= B.lista then return end
        ev.cancel = true
        local p = ev.player :: number
        core.storage_set("lista", "1")
        if core.bag_count(p, "wasteland:lista_passeggeri") == 0 then core.give_item(p, "wasteland:lista_passeggeri", 1) end
        for _, l in LIST do core.chat(p, l) end
        core.notice(p, "Hai la lista. Quattro passeggeri aspettano nei rottami lungo la strada: ascoltali e chiamali per nome.")
    end)
    core.event.on("core:net_message", function(ev) T.heard(ev.player :: number, ev.text :: string) end)

    core.command("wasteland", "-- meccanico | autobus | ospite N | forte | chiesa | buggy | pesa N | tobia | arpione N | chiesetta | velo | autodromo [bronzo, argento, oro] | divoratore N | spurgo, fila, palo, tamburino, trainati, casellante | rottami | nemici | capo: to each of them; the buggy, here; the weighbridge, where he is first met (2: the raiders, 3: the giant); him before he has gone, by his machine; the chase at that harpoon, 4 with him in tow; him caught, and the veil; the veil alone; the Road Eater, from its N-th part on (4: stuck in the gorge); one of the companies, there; some scrap; all the enemies again; the mission over again, and they too", "admin")
    core.event.on("core:command", function(ev)
        if ev.name ~= "wasteland" then return end
        local p = ev.player :: number
        local what, n = string.match(ev.args :: string, "^(%a+)%s*(%w*)$")
        local i = math.clamp(tonumber(n or "") or 1, 1, 4)
        local P = L.PLACES
        if what == "meccanico" then core.player_place(p, L.MECCANICO.x - 3, G + 1, L.MECCANICO.z - 3.5, 1, 0, 0)
        elseif what == "autobus" then core.player_place(p, P.bus.x - 6, G + 1, P.bus.z - 5, 1, 0, 0)
        elseif what == "ospite" then core.player_place(p, bodies[i].x - 4, G + 1, bodies[i].z, 1, 0, 0)
        elseif what == "forte" then core.player_place(p, P.fort.x - 34, G + 1, P.fort.z, 1, 0, 0)
        elseif what == "chiesa" then core.player_place(p, P.church.x + 0.5, G + 1, P.church.z - 26, 0, 0.1, 1)
        elseif what == "buggy" then
            buggy.gives()
            local x, y, z = core.player_pos(p)
            if x and y and z then buggy.leaves(p, x + 2, predoni.floor_near(x + 2, y, z) or y, z, math.pi) end
        elseif what == "pesa" then pesa.tries(p, i)
        elseif what == "arpione" then
            for k = 1, 4 do core.storage_set("invitato:" .. k, "1") end
            core.storage_set("dario", "1")
            chase.tries(p, i)
        elseif what == "tobia" then
            for k = 1, 4 do core.storage_set("invitato:" .. k, "1") end
            core.storage_set("dario", "1")
            chase.again(p)
        elseif what == "autodromo" then race.tries(p, n or "")
        elseif what == "velo" then
            if core.bag_count(p, "cimitero:velo_sposa") == 0 then core.give_item(p, "cimitero:velo_sposa", 1) end
        elseif what == "divoratore" then
            for k = 1, 4 do core.storage_set("invitato:" .. k, "1") end
            for _, k in { "dario", "tobia_preso", "tobia" } do core.storage_set(k, "1") end
            eater.tries(p, i)
        elseif what == "chiesetta" then
            for k = 1, 4 do core.storage_set("invitato:" .. k, "1") end
            for _, k in { "dario", "tobia_preso", "buggy" } do core.storage_set(k, "1") end
            core.storage_set("tobia", "")
            if core.bag_count(p, "cimitero:velo_sposa") == 0 then core.give_item(p, "cimitero:velo_sposa", 1) end
            core.player_place(p, P.church.x + 0.5, G + 1, P.church.z - 13, 0, 0, 1)
        elseif what and meetings.companies[what] then
            if what == "tamburino" then
                local x, y, z = core.player_pos(p)
                if x then for k = 0, 2 do predoni.come(x + 10, y, z - 4 + k * 4, nil) end end
            end
            if not meetings.calls(what, p) then core.chat(p, "Qui non c'è posto.") end
        elseif what == "rottami" then pay(p, 10)
        elseif what == "catena" then
            local x, y, z = core.player_pos(p)
            local lx, _, lz = core.player_look(p)
            if x and y and z then for _, s in { -2, 2 } do predoni.come(x + (lx or 0) * 11 - (lz or 1) * s, y, z + (lz or 1) * 11 + (lx or 0) * s, nil, 2) end end
        elseif what == "nemici" then
            local left = A.remain()
            A.again()
            core.chat(p, `Ne restavano {left}. Adesso sono di nuovo in piedi tutti e {A.remain()}.`)
        elseif what == "capo" then
            A.again()
            for k = 1, 4 do core.storage_set("invitato:" .. k, "") end
            core.storage_set("lista", "")
            core.storage_set("anime", "0")
            for _, k in { "dario", "tobia", "tobia_visto", "tobia_preso", "tobia_parlato", "arpioni", "buggy", "gara", "gara_coppa", "gara_tempo", "gara_tempo2", "gara_tempo3", "pesa", "atto2_w", "divora_parte", "divora_cisterne" } do core.storage_set(k, "") end
            table.clear(met)
        else core.chat(p, "/wasteland meccanico | autobus | ospite N | forte | chiesa | buggy | pesa N | tobia | arpione N | chiesetta | velo | autodromo [bronzo, argento, oro] | divoratore N | spurgo | fila | palo | tamburino | trainati | casellante | rottami | nemici | capo") end
    end)

    local ticks = 0
    local told: { [number]: boolean } = {}
    core.event.on("core:tick", function(ev)
        T.tick()
        W.step(ev.dt)
        guests_move(ev.dt)
        ticks += 1
        if ticks % 10 ~= 0 then return end
        meccanico_moves()
        local here: { [number]: boolean } = {}
        for _, p in core.players() do
            here[p] = true
            if not told[p] and ticks % 40 == 0 then         -- twice a client may not hear the first
                core.net.send(p, "rottami\t" .. scrap(p))
                core.net.send(p, "chiesa\t" .. (if chase.caught() then 1 else 0))
                local x = core.player_pos(p)
                if x then told[p] = ticks > 200 end
            end
        end
        for p in told do if not here[p] then told[p] = nil end end
    end)
end
