--!strict
-- Tobia, the cursed groom, in the little church he has been dragged to
-- (inseguimento.luau): beaten and tied, and laughing still. He laughs when he
-- is struck and when he is afraid, and has been for a long time; nothing said
-- to him gets through. Only now does the bride's veil bring him to his senses
-- (games/cimitero, velo_sposa.luau): it is not what beats him, and before he
-- is beaten there is nobody here to show it to. He gives up her ring, which he
-- had gone back for that day; and Death comes to say what it costs.
--
-- He cannot be hurt; struck, he laughs the more.
local L = require("./layout")
local T = require("./talk")
local F = require("./faces")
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
local death, leaves = 0, 0.0
local AFTER = {
    { "Si sente il vento. Non me lo ricordavo, il vento.", "plain" },
    { "Lo tengo piegato qui, sul cuore. È leggerissimo. Non so come facesse a inciamparci.", "happy" },
    { "Se vedi Lisandra dille che non rido più. Cioè, poco. Cioè, solo se mi viene da ridere davvero.", "happy" },
    { "Le corde le ho tolte da solo. Non volevo disturbare.", "plain" },
    { "La strada, di notte, mastica. Non dico per dire: si sente proprio masticare.", "scared" },
}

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
        { who = "tobia", look = "sad", say = "Dario gli anelli li aveva scordati alla locanda. Sono tornato indietro io, a prenderli. Poi la strada si è aperta." },
    }
    if had then
        table.insert(steps, { who = "tobia", look = "plain", say = "Il suo l'ho perso per strada, e l'ha ritrovato Dario. Se ce l'hai tu, o ce l'ha già lei, va bene così." })
    else
        table.insert(steps, { who = "tobia", look = "plain", say = "Il mio l'ho perso nella sabbia. Il suo no, il suo l'ho tenuto stretto. Portaglielo tu: io, se la vedo adesso, mi rimetto a ridere." })
    end
    table.insert(steps, { who = "tobia", look = "happy", say = "Il velo lo tengo io. Glielo rimetto quel giorno. Piano, così non inciampa." })
    local actors = actor()
    table.insert(steps, { wait = 30, run = function()
        death = core.spawn_mob("wasteland:morte", X - 2.1, Y, Z + 0.4)
        if death == 0 then return end
        core.mob_undying(death, true)
        V.new(death, "morte", "plain")
        core.mob_act(death, "clessidra", "cimitero:clessidra")
        core.mob_face(death, X, Z - 1.5)
        actors.morte = { id = death, name = "La Morte", colour = "235,235,235", voice = "wasteland:morte_say", beat = 34, up = 1.7, face = F.new(death) }
        C.burst("morte", X - 2.1, Y, Z + 0.4)
        core.play_sound("wasteland:sposa_morte", X - 2.1, Y + 1, Z + 0.4)
    end })
    for _, l in {
        { who = "morte", to = "tobia", say = "Hai smesso. Peccato: mi ero abituata a riconoscerti da lontano." },
        { who = "tobia", to = "morte", look = "scared", say = "Lei la conosco. Ogni volta che rido, lei passa." },
        { who = "morte", to = "tobia", say = "Passo e porto via qualcuno che ti somiglia. Il conto però è intero, ed è intestato a due." },
        { who = "tobia", to = "morte", look = "sad", say = "Due? Io non ho firmato niente." },
        { who = "morte", to = "tobia", say = "Lo so. Ha firmato lei. Chi ama legge sempre poco." },
        { who = "morte", say = "E tu, che vai e vieni. Quello che è passato di qua ha mangiato tutta una carovana, e una strada non si sazia mai.",
          run = function() if death ~= 0 then core.mob_act(death, "gira", "cimitero:clessidra") end end },
        { who = "morte", say = "La sabbia scende. Io ho tempo. È la strada che ha fame." },
        { wait = 20, run = function()
            if death == 0 then return end
            C.burst("morte", X - 2.1, Y, Z + 0.4)
            core.play_sound("wasteland:sposa_morte", X - 2.1, Y + 1, Z + 0.4)
            actors.morte = nil :: any
            leaves = 0.6
        end },
        { who = "tobia", look = "sad", say = "Io resto qui. Se esco e mi viene da ridere, qualcuno ci rimette." },
    } :: { any } do table.insert(steps, l) end
    T.start(p, actors, steps, function(_: any, whole: boolean)
        if death ~= 0 and leaves <= 0 then leaves = 0.01 end
        if not whole or calm() then return end
        if core.take_item(p, VELO, 1) == 0 then return end
        core.storage_set("tobia", "1")
        V.feel(id, "plain")
        if not had then
            core.give_item(p, FEDE, 1)
            core.notice(p, "L'anello di Lisandra. Dentro c'è scritto qualcosa, molto piccolo. Riportalo a lei, nel cimitero.")
        else
            core.notice(p, "Tobia ha smesso di ridere. L'anello di Lisandra va a lei, nel cimitero.")
        end
    end)
end
local function talks(p: number)
    if calm() then
        local l = AFTER[math.random(#AFTER)]
        return T.start(p, actor(), { { who = "tobia", look = l[2], say = l[1] } :: any }, function() V.feel(id, "plain") end)
    end
    core.storage_set("tobia_visto", "1")
    if core.bag_count(p, VELO) > 0 then return shown_veil(p) end
    T.start(p, actor(), {
        { who = "tobia", look = "mad", say = "Ah ah ah! Legato! Me lo merito. No, non me lo merito. No, sì. Ah ah ah!" },
        { who = "tobia", look = "mad", say = "Due ore, avevo detto. Vado e torno. Vado e torno! Ah ah... ah." },
    } :: Steps, function()
        core.notice(p, "L'hai preso, ma ride e non sente niente. Ci vuole qualcosa di lei: il velo. È nella cripta allagata del cimitero.")
    end)
end

-- `ready`: whether he has been caught.
function M.start(used: { (number, number) -> boolean }, ready: () -> boolean)
    table.insert(used, function(p: number, what: number): boolean
        if what ~= id or id == 0 then return false end
        talks(p)
        return true
    end)
    local again, told = 0.0, {} :: { [number]: boolean }
    core.event.on("core:tick", function(ev)
        V.tick()
        if leaves > 0 and death ~= 0 then
            leaves -= ev.dt
            core.mob_place(death, X - 2.1, Y - 8, Z + 0.4)
            if leaves <= 0 then
                core.mob_remove(death)
                death = 0
            end
        end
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
            if d < 11 * 11 and not told[p] and not ready() then
                told[p] = true
                core.notice(p, if core.bag_count(p, VELO) > 0 then "La chiesetta è vuota. Il velo serve dopo: prima Tobia va preso, e corre lungo la strada, più avanti." else "La chiesetta è vuota. Chi passa di qua corre, e ride.")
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
