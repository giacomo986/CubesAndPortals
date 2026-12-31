--!strict
-- Vela, before the Lantern and after it. She waits at the Morsalto's bow and
-- tells as much as she can bear to; when it is beaten she is on the old ship,
-- on its back, where there is a lab coat, and a lamp to light again.
--
-- What she has never told: that night she was the lookout, and it was she who
-- said to follow the light. The coat is of whoever carried her out of the
-- fire. She took the player for them; the sleeves say that it was not.
local COAT = 7                              -- the slot the lab coat is worn in (core.player_wear)
local L = require("./layout")
local T = require("./talk")
local F = require("./faces")
local V = require("./volti")
local M = {}
type Step = T.Step
core.register_mob("secca:vela", core.register_model("secca:vela", "vela.gltf"), 1000, 2.0, "worker", 0, 1, 1, "", 1, nil, false, nil, false, "mod:never")
V.setup("vela")
local KEY = "secca:chiave_faro"
core.register_item(KEY, 1)
core.register_model(KEY .. "_held", "chiave_faro_held.gltf")

local D = L.DECK
local BOW = { x = D.x + 0.9, y = D.y + L.HIGH, z = D.z - 7.5 }
local OLD = { x = L.BACK.x + 0.5, y = L.BACK.y + L.old_deck(), z = L.BACK.z - (L.OLD.a + 6) }
local ARRIVE = { x = D.x + 1.5, y = D.y + L.HIGH, z = D.z - 1.6 }   -- clear of the foremast: she is seen, and the light behind her
type Fight = { on: () -> boolean, over: () -> boolean, starts: (number, number?) -> (), ended: (number) -> (), again: (number) -> (), VOICES: { string } }
local fight: Fight
local id, where = 0, ""
local ending: number? = nil
local since = 0.0
-- While she waits: the sea, how long each has been aboard, and the voices out of the mist.
local sea, aboard, calls = 0, {} :: { [number]: number }, 24.0
-- And one voice that does not lie: Pepe and Bruno, by the stern (mods/miccia), for whoever goes to look.
-- Who is still on the way here (arrivo.luau, on their machine), and for how much longer at most.
local coming: { [number]: number } = {}
local here: { [number]: boolean } = {}
local noise: { [string]: number } = {}
local function comes(dt: number)
    for k, t in noise do noise[k] = if t > dt then t - dt else nil end
    for p in here do
        if core.player_pos(p) == nil then here[p], coming[p], aboard[p] = nil, nil, nil end
    end
    for _, p in core.players() do
        if not here[p] then here[p], coming[p] = true, 30 end
        local left = coming[p]
        if left == nil then continue end
        -- Said more than once: their machine may not have been listening yet.
        if left > 27 then core.net.send(p, "arrivo") end
        coming[p] = if left > dt then left - dt else nil
    end
end
-- What is heard of it: by whoever is on the way at the same time, once.
local function heard(p: number, text: string)
    if text == "arrivato" then coming[p] = nil
    elseif coming[p] and noise[text] == nil then
        if text == "strilla" then core.play_sound("secca:vela_urlo", D.x, 908, 2392) elseif text == "squarcia" then core.play_sound("secca:squarcio", D.x, D.y + 8, 1396) else return end
        noise[text] = 3
    end
end
local STERN = { x = D.x, y = D.y + L.HIGH, z = D.z + 6 }
local function visits()
    for _, p in core.players() do
        if (aboard[p] or 0) < 12 or T.of(p) then continue end
        local x, _, z = core.player_pos(p)
        if x == nil or z == nil then continue end
        pcall(function()
            core.event.emit("miccia:stage", { player = p, x = STERN.x, y = STERN.y, z = STERN.z, dx = 0, dz = -1, far = false })
            if z > STERN.z - 4.2 then core.event.emit("miccia:go", { player = p }) end
        end)
    end
end
local function waits(dt: number)
    visits()
    if sea == 0 then sea = core.sound_loop("secca:mare", D.x, D.y + 2, D.z, 90, 0.55) end
    if fight.over() then return end
    local first = core.storage_get("secca_detto") ~= "1"
    calls -= dt
    for _, p in core.players() do
        if coming[p] then continue end
        local was = aboard[p] or 0
        aboard[p] = was + dt
        if first and was < 2.5 and was + dt >= 2.5 and T.of(p) == nil then core.net.send(p, "grida\tVela: «Quassù, a prua. Vieni a vedere una cosa.»") end
        if calls <= 0 and T.of(p) == nil then core.net.send(p, "voce\t" .. fight.VOICES[math.random(#fight.VOICES)]) end
    end
    if calls <= 0 then
        calls = 26 + math.random() * 10
        core.play_sound("secca:voce", D.x + 6, D.y + L.HIGH + 2, D.z - 22)
    end
end

local function vela(at: { x: number, y: number, z: number }, name: string)
    local x, y, z = core.mob_pos(id)
    if id ~= 0 and x and y and z and where == name then
        -- A blow throws her as it throws anybody: she goes back to where she stood.
        if (x - at.x) ^ 2 + (z - at.z) ^ 2 > 0.5 or y < at.y - 0.5 then core.mob_place(id, at.x, at.y, at.z) end
        return
    end
    if id ~= 0 then core.mob_remove(id) end
    id = core.spawn_mob("secca:vela", at.x, at.y, at.z)
    where = name
    if id == 0 then return end
    core.mob_undying(id, true)
    V.new(id, "vela", "plain")
end
local function actor(): { [string]: T.Actor }
    return {
        vela = { id = id, name = "Vela", colour = "255,190,120", voice = "secca:vela_say", beat = 30, up = 1.6, face = F.new(id) },
        voce = { id = id, name = "Una voce, dalla nebbia", colour = "170,222,232", voice = "secca:voce", beat = 40, up = 1.6, face = F.new(id) },
    }
end

local AFTER = {
    { "Lascialo acceso. Costa olio, ma lo pago io.", "happy" },
    { "Stanotte è passata una barca. Ha visto il faro, ha girato al largo. È così che deve andare.", "happy" },
    { "Non le sento più. All'inizio non riuscivo a dormire, dal silenzio.", "plain" },
    { "Il camice è nella mia cabina. Un giorno troviamo a chi va bene.", "plain" },
    { "Chi portava quel camice, dopo, dov'è andato? A volte me lo chiedo, di notte.", "sad" },
    { "Dove andiamo adesso lo scegli tu. Io tengo il timone perché mi piace.", "happy" },
}

-- The way back: on a server where there is somewhere to go back to.
local function home(p: number)
    if not core.room_send(p, "") then core.notice(p, "Vela: «Con questa nebbia non si parte. Riproviamo fra un momento.»") end
end
local function goes(p: number)
    local yes, back = false, false
    local first = core.storage_get("secca_detto") ~= "1"
    local steps: { any } = if first then {
        { who = "vela", look = "plain", say = "Piano con la voce. Qui la nebbia ascolta." },
        { who = "vela", look = "plain", say = "Questa è la Secca. I portali non ci arrivano, le navi sì. Una volta sola, di solito." },
        { who = "vela", look = "scared", say = "La vedi quella luce? Sembra un faro. Sembra casa. Ci abbiamo creduto anche noi." },
        { ask = {
            { "Che cos'è?", { { who = "vela", look = "angry", say = "Un pesce. Grande come un porto, fatto di tutte le navi che si è preso. Il faro ce l'ha appeso davanti alla bocca. Io la chiamo la Lanterna." } } },
            { "È lei che ha preso la tua famiglia?", { { who = "vela", look = "sad", say = "Lei. La Lanterna. Il ponte bruciava e la luce era ancora lì, ferma, gentile. Come se ci aspettasse." } } },
        } },
        { who = "vela", look = "plain", say = "Chiama con le voci di chi si è presa. Sentirai la mia gente che dà ordini. Non sono ordini. Ascolta solo me." },
        { who = "vela", look = "plain", say = "Tre catene le reggono il faro. Tu prendi il timone, Ferro sta ai cannoni. Dove cade la luce, i relitti mordono: tieniti dietro alle carcasse." },
    } else { { who = "vela", look = "plain", say = "La luce gira ancora. Riprendiamo da dove eravamo?" } }
    local answers: { any } = {
        { "Andiamo a spegnerla.", { { who = "vela", look = "angry", say = "Vele al vento, ragazzi. E a chi vi chiama per nome, non rispondete.", run = function() yes = true end } } },
        { "Non ancora.", { { who = "vela", look = "plain", say = "Ho aspettato anni. Un altro po' non mi uccide." } } },
    }
    if core.room() ~= "" then
        table.insert(answers, { "Riportami a casa.", { { who = "vela", look = "plain", say = "Va bene. La luce non scappa. Quando vuoi, si torna qui.", run = function() back = true end } } })
    end
    table.insert(steps, { ask = answers })
    T.start(p, actor(), steps, function()
        V.feel(id, "plain")
        core.storage_set("secca_detto", "1")
        if yes then fight.starts(p) elseif back then home(p) end
    end)
end

-- On the old ship: what the voices say when nothing speaks with them any more.
local function ends(p: number)
    local gave = false
    local function gives()
        if gave then return end
        gave = true
        if core.bag_count(p, KEY) == 0 then core.give_item(p, KEY, 1) end
    end
    T.start(p, actor(), {
        { who = "vela", look = "sad", say = "Questo è il nostro ponte. Lì c'era il tavolo. Lì Nonno contava le stelle e sbagliava." },
        { who = "vela", look = "sad", say = "C'è una cosa che non ho detto a nessuno. Quella notte, di vedetta, c'ero io." },
        { who = "vela", look = "sad", say = "Ho visto la luce e ho gridato: «Seguiamola». L'ho detto io. Ero così contenta di averla vista per prima." },
        { ask = {
            { "Eri una bambina.", { { who = "vela", look = "sad", say = "Avevo buoni occhi. Era il mio lavoro, avere buoni occhi." } } },
            { "(resta in silenzio)", { { who = "vela", look = "sad", wait = 40 } } },
        } },
        { wait = 24, run = function() core.net.send(0, "voci") end },
        { who = "voce", say = "Vela. L'avevamo vista tutti, la luce." },
        { who = "voce", say = "L'avremmo seguita comunque. Eravamo stanchi, e sembrava casa. Scendi da lì, adesso. Il turno è finito." },
        { who = "vela", look = "scared", wait = 46 },
        { who = "vela", look = "sad", say = "Quella non era lei. Quella era mia madre." },
        { who = "vela", look = "plain", say = "...Guarda. Sotto l'albero. Il camice." },
        { who = "vela", look = "happy", say = "È il tuo! Te lo sei tolto per spegnermi il fuoco addosso, ed è rimasto qui. Provalo." },
        { wait = 50, run = function()
            core.net.send(p, "camice")
            core.player_wear(p, COAT, core.model_id("secca:camice"))
        end },
        { who = "vela", look = "plain", say = "Le maniche ti arrivano alle dita." },
        { who = "vela", look = "sad", say = "Eri più alto." },
        { ask = {
            { "Non ero io, Vela.", { { who = "vela", look = "sad", say = "No. Lo so. Credo di averlo saputo dal primo giorno." } } },
            { "Non lo so chi ero.", { { who = "vela", look = "sad", say = "Io sì. Eri un altro. Con le spalle più larghe, e la stessa faccia preoccupata." } } },
        } },
        { who = "vela", look = "plain", say = "Allora il debito l'ho pagato alla persona sbagliata. Era con chi portava questo." },
        { who = "vela", look = "happy", say = "Vuol dire che resto perché mi va. È la prima volta, sai? Non so bene come si fa." },
        { who = "vela", look = "plain", say = "Dammi una mano con quella lampada. Un faro serve, in un posto così. Basta che dica la verità." },
        { wait = 70, run = function()
            core.storage_set("lanterna", "guida")
            core.net.send(0, "guida\t1")
            local x, y, z = L.on(L.TOWER.a, 0, L.TOWER.top)
            core.play_sound("secca:faro_acceso", x, y, z)
        end },
        { who = "vela", look = "happy", say = "Ecco. Di qua si va via, non si arriva. Chiunque passi, lo capisce." },
        { who = "vela", look = "plain", say = "Questo era incastrato nella lente. È uno di quei pezzi che cerchi, no? Prendilo, prima che cambi idea.", run = gives },
    } :: { any }, function()
        gives()
        if core.storage_get("lanterna") ~= "guida" then
            core.storage_set("lanterna", "guida")
            core.net.send(0, "guida\t1")
        end
        ending = nil
        core.player_wear(p, COAT)
        core.notice(p, "Il pezzo della macchina custodito dalla Lanterna. Il faro adesso guida le navi fuori dalla Secca.")
        fight.again(p)
    end)
end

function M.start(f: any)
    fight = f
    core.event.on("core:world_ready", function()
        pcall(function()
            core.event.on("miccia:where", function(ev)      -- an admin's: before the stern, clear of the mast, long enough aboard
                if fight.on() then return end
                here[ev.player], coming[ev.player] = true, nil
                core.net.send(ev.player, "arrivo_no")
                aboard[ev.player] = math.max(aboard[ev.player] or 0, 12)
                core.player_place(ev.player, STERN.x + 1.7, STERN.y, STERN.z - 5, -0.3, 0, 0.95)
            end)
        end)
    end)
    fight.ended = function(p: number) ending, since = p, 0 end
    core.event.on("core:used_mob", function(ev)
        if ev.target ~= id or id == 0 then return end
        ev.cancel = true
        local p = ev.player :: number
        if T.of(p) or fight.on() or ending then return end
        if fight.over() then
            local l = AFTER[math.random(#AFTER)]
            local back = false
            local steps: { any } = { { who = "vela", look = l[2], say = l[1] } }
            if core.room() ~= "" then
                table.insert(steps, { ask = {
                    { "Resto ancora un po'.", {} },
                    { "Riportami a casa.", { { who = "vela", look = "happy", say = "Tieniti forte. Il vento è buono.", run = function() back = true end } } },
                } })
            end
            T.start(p, actor(), steps, function()
                V.feel(id, "plain")
                if back then home(p) end
            end)
        else goes(p) end
    end)
    local again = 0.0
    core.event.on("core:tick", function(ev)
        T.tick()
        V.tick()
        again -= ev.dt
        if again > 0 then return end
        again = 0.25
        comes(0.25)
        if fight.on() then
            if id ~= 0 then core.mob_remove(id) end
            id, where = 0, ""
            if sea ~= 0 then core.sound_loop_stop(sea) end
            sea = 0
            return
        end
        if ending then
            vela(OLD, "vecchia")
            since += 0.25
            local p = ending
            if core.player_pos(p) == nil then ending = nil
            elseif since > 2.2 and T.of(p) == nil and id ~= 0 then ends(p) end
            return
        end
        vela(BOW, "prua")
        waits(0.25)
        -- Whoever is nowhere comes to on the deck.
        local came = 0                             -- put there now: they are not seen there yet
        for _, p in core.players() do
            local x, y, z = core.player_pos(p)
            if x and y and z and (math.abs(x - D.x) > 8 or math.abs(z - D.z) > 18 or y < D.y + L.HIGH - 2) then
                -- One behind the other, not one inside the other.
                local n = came
                came += 1
                for _, q in core.players() do
                    local qx, _, qz = core.player_pos(q)
                    if q ~= p and qx and math.abs(qx - ARRIVE.x) < 1.2 and qz > ARRIVE.z - 0.7 and qz < D.z + 9 then n += 1 end
                end
                core.player_place(p, ARRIVE.x, ARRIVE.y + 0.05, ARRIVE.z + 1.3 * math.min(n, 6), 0, 0, -1)
            end
        end
        if id ~= 0 then
            local near, far = nil :: number?, 9 * 9
            for _, p in core.players() do
                local x, _, z = core.player_pos(p)
                if x and z and (x - BOW.x) ^ 2 + (z - BOW.z) ^ 2 < far then near, far = p, (x - BOW.x) ^ 2 + (z - BOW.z) ^ 2 end
            end
            if near and T.of(near) == nil then
                local x, _, z = core.player_pos(near)
                core.mob_face(id, x or 0, z or 0)
            elseif near == nil then core.mob_face(id, BOW.x, BOW.z - 9) end
        end
    end)
    core.event.on("core:net_message", function(ev)
        heard(ev.player :: number, ev.text :: string)
        T.heard(ev.player :: number, ev.text :: string)
    end)
end
return M
