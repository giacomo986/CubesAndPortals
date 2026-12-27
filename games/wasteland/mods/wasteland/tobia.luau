--!strict
-- Tobia, the cursed groom, in the little church he has been dragged to
-- (inseguimento.luau): beaten and tied, and laughing still. He was happy to
-- be getting married, and still would be: the Road Eater swallowed him on his
-- way back. He laughs when he is struck, and has been for a long time; nothing
-- said to him gets through. Only now does the bride's veil bring him to his senses
-- (games/cimitero, velo_sposa.luau): it is not what beats him, and before he
-- is beaten there is nobody here to show it to. He gives up her ring, which he
-- had gone back for that day; and Death comes to say what it costs.
--
-- Then he has an idea: he can do one thing, be struck and be one more, and the
-- Road Eater is big enough for it (divoratore.luau). He goes with whoever
-- drives, and jokes about it all the way, as serious as ever; beaten the
-- worm, he is back here, and there is one of him.
--
-- He cannot be hurt; struck, he laughs the more.
local L = require("./layout")
local T = require("./talk")
local signs = require("./segni")
local F = require("./faces")
local oscuro = require("./oscuro")
local V = require("./volti")
local C = require("./cose")
type Steps = { T.Step }
local VELO, FEDE = "cimitero:velo_sposa", "wasteland:fede"
core.register_item(VELO, 1)
core.register_model(VELO .. "_held", "velo_sposa_held.gltf")
core.register_mob("wasteland:tobia", core.register_model("wasteland:tobia", "tobia.gltf"), 1000, 2.0, "worker", 0, 1, 1)
V.setup("tobia", true)
core.register_item("cimitero:clessidra", 1)
core.register_model("cimitero:clessidra_held", "clessidra_held.gltf")
core.register_mob("wasteland:morte", core.register_model("wasteland:morte", "morte.gltf"), 1000, 2.0, "worker", 0, 1, 1)
V.setup("morte")

local P = L.PLACES.church
local X, Y, Z = P.x + 0.5, L.G + 1, P.z + 4.5
local M = {}
local id, laughs, chuckle, blows, looks = 0, 0.0, 0.0, 0, ""
local death = 0
local function away()
    local id = death
    death = 0
    if id ~= 0 then oscuro.goes(id) end
end

-- Before he goes, once he has offered to: he has a talent, and no illusions about it.
local READY = {
    { "Quando vuoi. Io sono pronto in undici, ma ne basta uno.", "plain" },
    { "Ho fatto ordine fra le mie copie. Ci siamo messi in fila. Non finiva.", "plain" },
    { "Ti serve qualcuno che le prenda bene? Le prendo benissimo. È l'unico complimento che mi fanno.", "happy" },
    { "Basta il buggy. Salgo dietro io: sono leggero, preso uno alla volta.", "plain" },
    { "Si sente il vento. Non me lo ricordavo, il vento.", "plain" },
    { "La strada, di notte, mastica. Non dico per dire: si sente proprio masticare.", "scared" },
    { "Se non torno, qui intorno dovrebbe esserci un ricambio.", "plain" },
}
-- And after: one of him.
local ONE = {
    { "Il velo lo tengo piegato qui, sul cuore. È leggerissimo. Non so come facesse a inciamparci.", "happy" },
    { "Stamattina mi sono salutato e non ha risposto nessuno. Che pace.", "happy" },
    { "Ho apparecchiato per dodici. Forza dell'abitudine.", "plain" },
    { "Adesso, se mi colpiscono, fa male e basta. Prima almeno c'era compagnia.", "happy" },
    { "Uno solo. Il sarto non ci crederà.", "happy" },
    { "Provo a essere puntuale. Prima mandavo avanti un altro.", "plain" },
    { "La strada, di notte, non mastica più. Si sente il vento. E io che parlo da solo, ma stavolta davvero da solo.", "plain" },
}
type Eater = { allied: () -> boolean, over: () -> boolean }
local eater: Eater = { allied = function() return false end, over = function() return false end }

local function calm(): boolean return core.storage_get("tobia") == "1" end
local function does(clip: string, look: string)
    if id == 0 or looks == clip .. look then return end
    looks = clip .. look
    core.mob_act(id, clip, "")
    V.feel(id, look)
end
local function laugh() core.play_sound("wasteland:tobia_ride", X, Y + 1.6, Z) end

local function actor(): { [string]: T.Actor }
    return { tobia = { id = id, name = if calm() then "Tobia" else "Lo sposo", colour = "255,214,170", voice = "wasteland:mormorio_man", beat = 34, up = 1.6, face = F.new(id) } }
end
-- Whoever has it, of those who are there: a friend may be the one to carry it.
local function veiled(p: number): boolean
    if core.bag_count(p, VELO) > 0 then return true end
    for _, q in core.players() do
        local x, y, z = core.player_pos(q)
        if x and y and z and (x - X) ^ 2 + (z - Z) ^ 2 < 9 * 9 and math.abs(y - Y) < 5 and core.bag_count(q, VELO) > 0 then return true end
    end
    return false
end
local function shown_veil(p: number)
    -- Whoever put an end to Dario before it was the groom who had them (invitati.luau) has had the ring from there.
    local had = core.storage_get("invitato:3") == "1" and core.storage_get("dario") ~= "1"
    local steps: { any } = {
        { who = "tobia", look = "scared", say = "Ah ah... Ah.", run = function()
            does("", "scared")
            C.burst("anima", X, Y, Z - 1)
        end },
        { who = "tobia", look = "scared", say = "Quello è suo. Ci inciampava tutte le volte che se lo provava, e io ridevo. Ridevo e basta, allora. Era facile." },
        { who = "tobia", look = "sad", say = "Senti? Non sto ridendo. Non mi ricordavo che ci fosse il vento, qui fuori." },
        { ask = {
            { "Lisandra ti aspetta.", { { who = "tobia", look = "sad", say = "Le avevo detto due ore. Non una di più, le avevo detto." } } },
            { "È lei che mi manda.", { { who = "tobia", look = "happy", say = "Allora è ancora capace di mandare la gente a fare le cose. È lei, sì. È proprio lei." } } },
        } },
        { who = "tobia", look = "sad", say = "Al borgo l'orologio era già fermo, e Dario aveva scordato gli anelli. Sono andato a prenderli con una parte degli invitati, e la strada ci ha portati in un mondo a parte." },
        { who = "tobia", look = "sad", say = "Non vedevo l'ora di tornare da lei. Poi la strada si è aperta, e quello che c'era sotto ci ha inghiottiti tutti. Ci tengo a dirlo: non sono scappato. Sono stato mangiato." },
    }
    if had then
        table.insert(steps, { who = "tobia", look = "plain", say = "Il suo l'ho perso per strada, e l'ha ritrovato Dario. Se ce l'hai tu, o ce l'ha già lei, va bene così." })
    else
        table.insert(steps, { who = "tobia", look = "plain", say = "Il mio l'ho perso nella sabbia. Il suo no, il suo l'ho tenuto stretto. Portaglielo tu: io, se la vedo adesso, mi rimetto a ridere." })
    end
    table.insert(steps, { who = "tobia", look = "happy", say = "Il velo lo tengo io. Glielo rimetto quel giorno. Piano, così non inciampa." })
    local actors = actor()
    table.insert(steps, { wait = 92, run = function()
        death = oscuro.comes("wasteland:morte", "cimitero:clessidra", X - 2.1, Y, Z + 0.4, X, Z - 1.5, 1.3, 1.25)
        if death == 0 then return end
        V.new(death, "morte", "plain")
        actors.morte = { id = death, name = "La Morte", colour = "235,235,235", voice = "wasteland:morte_say", beat = 34, up = 1.7, face = F.new(death) }
        core.play_sound("wasteland:sposa_morte", X - 2.1, Y + 1, Z + 0.4)
    end })
    for _, l in {
        { who = "morte", to = "tobia", say = "Hai smesso. Peccato: mi ero abituata a riconoscerti da lontano." },
        { who = "tobia", to = "morte", look = "scared", say = "Lei la conosco. Ogni volta che rido, lei passa." },
        { who = "morte", to = "tobia", say = "Passo e porto via qualcuno che ti somiglia. Il conto però è intero, ed è intestato a due." },
        { who = "tobia", to = "morte", look = "sad", say = "Due? Io non ho firmato niente." },
        { who = "morte", to = "tobia", say = "Lo so. Ha firmato lei, il giorno che ero venuta per due. Chi ama legge sempre poco, e io aspetto." },
        { who = "morte", say = "E tu, che vai e vieni. Quello che è passato di qua ha mangiato tutta una carovana, e una strada non si sazia mai.",
          run = function() if death ~= 0 then core.mob_act(death, "gira", "cimitero:clessidra") end end },
        { who = "morte", say = "La sabbia scende. Io ho tempo. È la strada che ha fame." },
        { wait = 80, run = function()
            actors.morte = nil :: any
            away()
        end },
        { who = "tobia", look = "sad", say = "Io resto qui. Se esco e mi viene da ridere, qualcuno ci rimette." },
    } :: { any } do table.insert(steps, l) end
    T.start(p, actors, steps, function(s: T.Scene, whole: boolean)
        away()
        if not whole or calm() then return end
        local all, given = T.with(s), 0
        for _, q in all do given += core.take_item(q, VELO, 1) end
        if given == 0 then return end
        core.storage_set("tobia", "1")
        V.feel(id, "plain")
        for _, q in all do if not had then
            if core.bag_count(q, FEDE) == 0 then core.give_item(q, FEDE, 1) end
            core.notice(q, "L'anello di Lisandra. Dentro c'è scritto qualcosa, molto piccolo. Riportalo a lei, nel cimitero.")
        else
            core.notice(q, "Tobia ha smesso di ridere. L'anello di Lisandra va a lei, nel cimitero.")
        end end
    end)
end
-- What he can do, offered.
local function offers(p: number)
    local yes = false
    T.start(p, actor(), {
        { who = "tobia", look = "plain", say = "Ci ho pensato. So fare una cosa sola: farmi picchiare. Sarebbe un peccato non metterla a frutto." },
        { ask = {
            { "In che senso?", { { who = "tobia", look = "plain", say = "Mi colpiscono, rido, e ne resta uno in più. Di me. In famiglia c'era chi suonava il pianoforte." } } },
            { "Ti serve un nemico più grosso.", { { who = "tobia", look = "happy", say = "Appunto. Ne conosco uno lungo quasi duecento metri, e a digiuno." } } },
        } },
        { who = "tobia", look = "scared", say = "Quello che ha mangiato la carovana passa ancora sotto la strada. Beve petrolio e mastica camion. Io gli sono rimasto sullo stomaco." },
        { who = "tobia", look = "plain", say = "Finora le mie copie sono andate ai predoni, che sono gente che si accontenta. Vorrei darle a qualcuno che se le meriti." },
        { who = "tobia", look = "plain", say = "Il piano è semplice, l'ho votato all'unanimità. Tu guidi. Io sto dietro, composto, e al momento giusto mi faccio colpire." },
        { who = "tobia", look = "plain", say = "Le copie gli entrano nei motori e toccano tutto. Nessuno di noi capisce niente di motori: è questo il bello." },
        { ask = {
            { "Andiamo.", { { who = "tobia", look = "happy", say = "Prendi il buggy e corri oltre la chiesetta. Se vedi cadere uno di me non fermarti: non sono io quello importante. Credo.", run = function() yes = true end } } },
            { "Non ancora.", { { who = "tobia", look = "plain", say = "Con calma. Di me ce n'è per tutti." } } },
        } },
    } :: { any }, function(s: T.Scene)
        V.feel(id, "plain")
        if not yes then return end
        core.storage_set("atto2_w", "1")
        for _, q in T.with(s) do core.notice(q, "Tobia viene con te. Sali sul buggy e corri sulla strada larga, oltre la chiesetta.") end
    end)
end
local KEY = "wasteland:chiave_mondo"
core.register_item(KEY, 1)
core.register_model(KEY .. "_held", "chiave_mondo_held.gltf")
local ended: number?, since = nil, 0.0
function M.ended(p: number) ended, since = p, 0 end
-- The worm is dead, and there is one of him. Death counts too, and does not say who opened the account.
local function after(p: number)
    local gave = false
    local actors = actor()
    local function gives(s: T.Scene)
        if gave then return end
        gave = true
        for _, q in T.with(s) do if core.bag_count(q, KEY) == 0 then core.give_item(q, KEY, 1) end end
    end
    T.start(p, actors, {
        { who = "tobia", look = "plain", say = "Mi sono contato tre volte. Viene sempre uno." },
        { who = "tobia", look = "happy", say = "Dovrei essere contento. È che non mi ero mai trovato in minoranza." },
        { who = "tobia", look = "sad", say = "Nell'autobus che aveva in coda c'era ancora la nostra fotografia. La carovana intera, tutti che ridono. Io sono quello che guarda l'orologio." },
        { who = "tobia", look = "sad", say = "Due ore, avevo detto. Dieci di loro oggi hanno smesso di aspettare. È un inizio." },
        { wait = 92, run = function()
            death = oscuro.comes("wasteland:morte", "cimitero:clessidra", X - 2.1, Y, Z + 0.4, X, Z - 1.5, 1.3, 1.25)
            if death == 0 then return end
            V.new(death, "morte", "plain")
            actors.morte = { id = death, name = "La Morte", colour = "235,235,235", voice = "wasteland:morte_say", beat = 34, up = 1.7, face = F.new(death) }
            core.play_sound("wasteland:sposa_morte", X - 2.1, Y + 1, Z + 0.4)
        end },
        { who = "morte", to = "tobia", say = "Uno. Finalmente un numero che so leggere." },
        { who = "tobia", to = "morte", look = "happy", say = "Allora il conto è chiuso. Per una volta pago io, e in contanti." },
        { who = "morte", to = "tobia", say = "Un conto si chiude quando smette di scrivere chi l'ha aperto.",
          run = function() if death ~= 0 then core.mob_act(death, "gira", "cimitero:clessidra") end end },
        { who = "tobia", to = "morte", look = "scared", say = "E chi l'ha aperto?" },
        { who = "morte", to = "tobia", say = "Chi comincia dalla fine." },
        { who = "morte", say = "La strada ha smesso di mangiare. Ascolta bene, adesso: il silenzio viene da un'altra parte." },
        { who = "morte", to = "tobia", say = "Chi guida, vada. Chi aspetta, aspetti ancora." },
        { wait = 80, run = function()
            actors.morte = nil :: any
            away()
        end },
        { who = "tobia", look = "plain", say = "Resto, allora. Sono uno solo: dovrebbe essere più facile stare fermo." },
        { who = "tobia", look = "plain", say = "Questa era incastrata fra i suoi denti. Apre questo posto. Io l'avevo scambiata per un mio bottone.", run = gives },
        { who = "tobia", look = "happy", say = "Se vedi Lisandra, dille che sono rimasto in uno. Dillo tu: detto da me, chiederebbe quale." },
    } :: { any }, function(s: T.Scene)
        gives(s)
        away()
        V.feel(id, "plain")
        for _, q in T.with(s) do core.notice(q, "La chiave della wasteland. Dieci anime si sono spente, e alla stazione è tornato il petrolio.") end
    end)
end
local function talks(p: number)
    if calm() then
        if eater.over() then
            if core.bag_count(p, KEY) == 0 then return after(p) end
        elseif not eater.allied() then return offers(p) end
        local list = if eater.over() then ONE else READY
        local l = list[math.random(#list)]
        return T.start(p, actor(), { { who = "tobia", look = l[2], say = l[1] } :: any }, function() V.feel(id, "plain") end)
    end
    core.storage_set("tobia_visto", "1")
    if veiled(p) then return shown_veil(p) end
    T.start(p, actor(), {
        { who = "tobia", look = "mad", say = "Ah ah ah! Legato! Me lo merito. No, non me lo merito. No, sì. Ah ah ah!" },
        { who = "tobia", look = "mad", say = "Due ore, avevo detto. Vado e torno. Vado e torno! Ah ah... ah." },
    } :: Steps, function(s: T.Scene)
        for _, q in T.with(s) do core.notice(q, "L'hai preso, ma ride e non sente niente. Ci vuole qualcosa di lei: il velo. È nella cripta allagata del cimitero.") end
    end)
end

signs.over(function() return id end, 1.95, function(p: number): signs.Sign
    if not calm() then return if core.bag_count(p, VELO) > 0 then "next" elseif core.storage_get("tobia_visto") ~= "1" then "new" else nil end
    if eater.over() then return if core.bag_count(p, KEY) == 0 then "next" else nil end
    return if eater.allied() then nil else "new"
end)

-- `ready`: whether he has been caught.
function M.start(used: { (number, number) -> boolean }, ready: () -> boolean, worm: Eater)
    oscuro.start("wasteland")
    eater = worm
    table.insert(used, function(p: number, what: number): boolean
        if what ~= id or id == 0 then return false end
        talks(p)
        return true
    end)
    local again, told = 0.0, {} :: { [number]: boolean }
    core.event.on("core:tick", function(ev)
        V.tick()
        laughs -= ev.dt
        chuckle -= ev.dt
        again -= ev.dt
        if again > 0 then return end
        again = 0.25
        local near: number?, far = nil, 60 * 60
        for _, p in core.players() do
            local x, y, z = core.player_pos(p)
            if x == nil or y == nil or z == nil then continue end
            local d = (x - X) ^ 2 + (z - Z) ^ 2
            if d < far then near, far = p, d end
            if d < 11 * 11 and not told[p] and not ready() and not calm() then
                told[p] = true
                core.notice(p, if core.bag_count(p, VELO) > 0 then "La chiesetta è vuota. Il velo serve dopo: prima Tobia va preso, e sta più avanti, dove la strada si allarga." elseif core.storage_get("pesa") ~= "fine" and core.storage_get("tobia_parlato") ~= "1" then "La chiesetta è vuota. Poco prima, alla pesa dei camion, c'è qualcuno." else "La chiesetta è vuota. Più avanti, sulla strada, si sente un motore.")
            end
        end
        if id ~= 0 and core.mob_pos(id) == nil then id = 0 end
        if near == nil or not ready() then
            if id ~= 0 then core.mob_remove(id) end
            id = 0
            C.clear("legato")
            return
        end
        if calm() then C.clear("legato") else
            -- Tied: from round him to the pews and the floor.
            for k, to in { { -3.4, 0.4, -1.2 }, { 3.4, 0.4, -1.2 }, { -2.6, 0.1, 1.6 }, { 2.6, 0.1, 1.6 } } do
                C.line("legato" .. k, "wasteland:catena", C.at(X + to[1] * 0.08, Y + 1.0 + k % 2 * 0.22, Z + to[3] * 0.1), C.at(X + to[1], Y + to[2], Z + to[3]), 0.3, 0.12)
            end
        end
        if id == 0 then
            id = core.spawn_mob("wasteland:tobia", X, Y, Z)
            if id == 0 then return end
            core.mob_undying(id, true)
            looks, blows = "", 0
            V.new(id, "tobia", if calm() then "plain" else "mad")
            does(if calm() then "" else "laugh", if calm() then "plain" else "mad")
        end
        local x, _, z = core.mob_pos(id)
        if x and z and (x - X) ^ 2 + (z - Z) ^ 2 > 0.3 then core.mob_place(id, X, Y, Z) end
        local px, _, pz = core.player_pos(near)
        if px and pz and far < 14 * 14 then core.mob_face(id, px, pz) else core.mob_face(id, X, Z - 9) end
        local n = core.mob_blows(id)
        if n > blows then
            blows, laughs = n, 3.5
            laugh()
            chuckle = 1.9
        end
        if T.of(near) then return end
        if ended then
            since += 0.25
            if since < 2 then return end                 -- the dark lifts first
            local p = ended
            ended = nil
            if core.player_pos(p) then return after(p) end
        end
        if not calm() or laughs > 0 then
            does("laugh", "mad")
            if chuckle <= 0 and far < 40 * 40 then
                chuckle = 2 + math.random() * 1.5
                laugh()
            end
        else
            does("", "plain")
        end
    end)
end
return M
