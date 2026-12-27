--!strict
-- The gravedigger, the souls and the first mission, "Le lapidi scambiate"
-- (docs/SPOSI_E_ORCO.it.md): the fracture has shuffled the stones along the
-- avenue, and four souls stand each before another's grave. The player reads
-- the epitaphs, listens to who each soul was, walks it to its own stone and
-- fights off what comes for it: the brazier takes the soul's flame only from
-- somebody who fights well enough (stile.luau, Crudele or better). The last
-- of what the seamstress says is a name: Lisandra.
--
-- What is done is the world's, not a player's, and kept in its file. The souls
-- brought back are counted under `anime`, for the pact with Death.
local foes = require("./lottatori")
local A = require("./conta")
local L = require("./layout")
local T = require("./talk")
local F = require("./faces")
local rise = require("./rise")
local duello = require("./duello")
local signs = require("./segni")
type Steps = { T.Step }

local EPITAPHS = {
    "Anselmo, fabbro. Il ferro lo ascoltava.",
    "Caterina, moglie devota. Ha aspettato fino in fondo.",
    "Ulisse, campanaro. Ha suonato per tutti, una volta anche per sé.",
    "Norina, sarta. L'ultimo abito non l'ha consegnato.",
}

-- `waits`: the grave it is found at. Its own is the one of its number.
type Soul = { kind: string, colour: string, waits: number, up: number, who: string, first: Steps, wrong: string, home: Steps }
local SOULS: { Soul } = {
    { kind = "anima_fabbro", colour = "134,200,255", waits = 2, up = 1.5, who = "Un'anima dalle mani grandi", first = {
        { who = "anima", say = "Qui c'è scritto \"moglie devota\". Io ero un fabbro." },
        { who = "anima", say = "Non mi offendo. Ma mia moglie, se lo legge, ride per l'eternità." },
    }, wrong = "Non è questa. Qui sotto non sento odore di ferro.", home = {
        { who = "anima", say = "Fabbro. Ecco. Una parola sola, e ci sto dentro tutto." },
        { who = "anima", say = "Se passi dal cancello, guardalo bene: l'ho fatto io. Cigola apposta." },
    } },
    { kind = "anima_moglie", colour = "168,216,255", waits = 3, up = 1.45, who = "Un'anima col velo", first = {
        { who = "anima", say = "Mi hanno messa sotto un campanaro. Io le campane le ho solo aspettate." },
        { who = "anima", say = "Mio marito tornava quando suonavano. Una sera hanno suonato, e basta." },
    }, wrong = "No. Questa parla di qualcun altro. Io aspettavo, e nient'altro.", home = {
        { who = "anima", say = "\"Ha aspettato fino in fondo.\" Sì. E adesso so dov'è il fondo." },
        { who = "anima", say = "C'è una sposa, qui, che aspetta peggio di me. Quando passa, le campane si vergognano." },
    } },
    { kind = "anima_campanaro", colour = "144,184,255", waits = 4, up = 1.5, who = "Un'anima un po' sorda", first = {
        { who = "anima", say = "Come? Parla forte. Quarant'anni di campane." },
        { who = "anima", say = "Sulla pietra c'è un ago e un filo. Io in vita mia ho tirato solo corde." },
    }, wrong = "Come? No, no. Qui è troppo silenzioso per me.", home = {
        { who = "anima", say = "Una volta anche per me. Me la ricordo, quella. Stonata." },
        { who = "anima", say = "Se senti battere un rintocco mentre combatti, sono io. Vuol dire che stai andando bene." },
    } },
    { kind = "anima_sarta", colour = "184,200,255", waits = 1, up = 1.45, who = "Un'anima con le dita punte", first = {
        { who = "anima", say = "Fabbro, dice qui. Ho avuto un ditale, al massimo." },
        { who = "anima", say = "Portami via, per favore. Ho un lavoro lasciato a metà e questa pietra mi confonde." },
    }, wrong = "Non è la mia. La mia ha un debito scritto sopra.", home = {
        { who = "anima", say = "\"L'ultimo abito non l'ha consegnato.\" Hanno dovuto scriverlo proprio." },
        { who = "anima", say = "Gli abiti erano due. Uno lei è venuta a prenderselo da sola, quella notte, e non mi ha pagata. Quello vero, bianco, delle nozze, deve ancora ritirarlo." },
        { who = "anima", say = "Il cartellino però l'ho tenuto io. Tieni. C'è il nome: Lisandra." },
    } },
}

core.register_item("cimitero:pala", 1, "", 1, 4.0, "soil", 5, "", 0, 0)
core.register_model("cimitero:pala_held", "pala_held.gltf")
core.register_item("cimitero:pala_affilata", 1, "", 1, 5.0, "soil", 8, "", 0, 0)
core.register_model("cimitero:pala_affilata_held", "pala_affilata_held.gltf")
core.register_item("cimitero:cartellino", 1)
core.register_model("cimitero:cartellino_held", "cartellino_held.gltf")

for _, k in { "becchino", "anima_fabbro", "anima_moglie", "anima_campanaro", "anima_sarta" } do
    core.register_mob("cimitero:" .. k, core.register_model("cimitero:" .. k, k .. ".gltf"), 20, 3.2, "worker", 0, 1, 1)
end

-- Who guards each stone, and who follows each soul to it: no more than these (conta.luau).
for i = 1, 4 do
    A.meets("lapide" .. i, { { 0, "scheletro", "scheletro", "scheletro" }, { 0, "scheletro", "scheletro", "scheletro" } })
    A.meets("scorta" .. i, { { 0, "scheletro" }, { 0, "scheletro" } })
end

return function(B: { [string]: number }, stile: any, monsters: any, unfound: () -> ())
    local function comes(m: A.Meeting, x: number, y: number, z: number, r: number)
        A.brings(m, function(what) return monsters.near(what, x, y, z, r) ~= 0 end)
    end
    local G, AX = L.G, L.AX
    local now = 0.0

    local function lit(i: number): boolean return core.storage_get("lapidi:" .. i) == "1" end
    local function brought(): number
        local n = 0
        for i = 1, 4 do if lit(i) then n += 1 end end
        return n
    end

    local function brazier(i: number): (number, number, number)
        local g = L.GRAVES[i]
        return AX + g.u + (if g.u < 0 then 1 else -1), G + 1, g.z - 2
    end
    local function before(i: number): (number, number)   -- where one stands to read that stone
        local g = L.GRAVES[i]
        return AX + g.u + 0.5, g.z - 0.5
    end

    -- ---------------------------------------------------------- the souls
    type Ghost = { id: number, follows: number?, flame: number, waves: number, rising: number?, risen: (() -> ())?, told: number, x: number, y: number, z: number }
    local souls: { Ghost } = {}
    for i = 1, 4 do
        local x, z = before(SOULS[i].waits)
        souls[i] = { id = 0, flame = 0, waves = 0, told = 0, x = x, y = G + 1, z = z }
    end

    local function actor(id: number, name: string, colour: string, voice: string, beat: number, up: number): T.Actor
        return { id = id, name = name, colour = colour, voice = voice, beat = beat, up = up, face = F.new(id) }
    end

    local function talk_to(p: number, i: number)
        local s, g = SOULS[i], souls[i]
        local steps: Steps
        if g.follows == p then
            steps = { { who = "anima", say = "Ti seguo. Leggi le pietre: la mia dice chi ero." },
                      { ask = { { "Andiamo.", {} }, { "Aspettami qui.", { { run = function() g.follows = nil end } } } } } }
        else
            steps = table.clone(s.first)
            table.insert(steps, { ask = {
                { "Vieni con me, cerchiamo la tua pietra.", {
                    { who = "anima", say = "Vengo. Ma non sarò l'unica cosa a seguirti.", run = function()
                        g.follows = p
                        g.waves = 2
                    end } } },
                { "Torno dopo.", { { who = "anima", say = "Dopo. Qui è sempre dopo." } } },
            } })
        end
        T.start(p, { anima = actor(g.id, s.who, s.colour, "cimitero:anima_say", 16, s.up) }, steps, function() end)
    end

    -- At peace: it lifts its face, and the sky opens and takes it (cielo.luau draws that, regia.luau looks at it).
    local function rises(g: Ghost)
        local x, y, z = core.mob_pos(g.id)
        if x == nil then return end
        g.rising, g.x, g.y, g.z = 0, x, y, z
        core.mob_place(g.id, x, y, z)
        core.mob_act(g.id, "pace")
        core.play_sound("cimitero:ascesa", x, y + 2, z)
        for _, p in core.players() do
            local px, _, pz = core.player_pos(p)
            if px and (px - x) ^ 2 + (pz - z) ^ 2 < 14 * 14 then duello.spares(p, rise.GONE + 2) end
        end
        monsters.hush(rise.GONE + 2)
        core.net.send(0, string.format("ascende\t%d\t%.2f\t%.2f\t%.2f", g.id, x, y, z))
    end

    local function flame_up(i: number, p: number)
        local s, g = SOULS[i], souls[i]
        local x, y, z = brazier(i)
        core.set_block(x, y, z, B.braciere_acceso)
        core.storage_set("lapidi:" .. i, "1")
        core.storage_set("anime", tostring((tonumber(core.storage_get("anime")) or 0) + 1))
        core.play_sound("cimitero:fiamma", x, y, z)
        core.net.send(0, string.format("fiamma\t%.2f\t%.2f\t%.2f", x + 0.5, y + 1, z + 0.5))
        g.follows = nil
        T.start(p, { anima = actor(g.id, s.who, s.colour, "cimitero:anima_say", 16, s.up) }, s.home, function(heard: T.Scene)
            local all = T.with(heard)
            if i == 4 then for _, q in all do core.give_item(q, "cimitero:cartellino", 1) end end
            local n = brought()
            g.risen = function()
                for _, q in all do core.notice(q, if n == 2 then "Due anime in pace. In mezzo al viale, ai piedi della Dama, le mani di pietra si sono aperte."
                    elseif n < 4 then `Un'anima al suo posto. Lapidi rimesse in ordine: {n} su 4.`
                    else "Le quattro lapidi sono in ordine. Torna dal Becchino.") end
            end
            rises(g)
        end)
    end

    local function souls_move(dt: number)
        for i, g in souls do
            if lit(i) and g.rising == nil and g.id == 0 then continue end
            local ox, oz = before(SOULS[i].waits)
            if g.id == 0 then
                for _, p in core.players() do
                    local px, _, pz = core.player_pos(p)
                    if px and (px - ox) ^ 2 + (pz - oz) ^ 2 < 60 * 60 then
                        g.x, g.z = ox, oz
                        g.id = core.spawn_mob("cimitero:" .. SOULS[i].kind, ox, G + 1, oz)
                        if g.id ~= 0 then
                            core.mob_undying(g.id)
                            stile.spared[g.id] = true
                        end
                        break
                    end
                end
                continue
            end
            local x, y, z = core.mob_pos(g.id)
            if x == nil then
                g.id, g.follows = 0, nil
                continue
            end
            if g.rising then                      -- home: up, turning, and out
                local was = g.rising
                g.rising = was + dt
                if was < rise.RISES and g.rising >= rise.RISES then core.mob_act(g.id, "ascesa") end
                core.mob_place(g.id, g.x, g.y + rise.up(g.rising), g.z)
                -- Out of everybody's sight first, and only then gone: what is taken away in sight falls down dead.
                if was < rise.GONE and g.rising >= rise.GONE then
                    for _, p in core.players() do core.mob_unseen(g.id, p) end
                end
                if g.rising >= rise.GONE + 1 then
                    core.mob_remove(g.id)
                    g.id, g.rising = 0, nil
                    if g.risen then g.risen() end
                    g.risen = nil
                end
                continue
            end
            local p = g.follows
            if p == nil then                      -- waiting: a blow that moved it is forgotten
                if (x - g.x) ^ 2 + (z - g.z) ^ 2 > 1 then core.mob_goto(g.id, g.x // 1, G + 1, g.z // 1) end
                continue
            end
            g.x, g.z = x, z
            local px, py, pz = core.player_pos(p)
            if px == nil then
                g.follows = nil
                continue
            end
            local far = math.sqrt((px - x) ^ 2 + (py - y) ^ 2 + (pz - z) ^ 2)
            local talking = T.of(p) ~= nil
            if far > 26 then
                core.mob_place(g.id, px, py, pz)
            elseif far > 3.2 and not talking then
                core.mob_goto(g.id, px // 1, (py + 0.01) // 1, pz // 1)
            elseif core.mob_going(g.id) then
                core.mob_place(g.id, x, y, z)
            end
            -- What follows a soul about: two at a time, a little behind.
            if g.waves > 0 and not talking then
                g.waves -= 1
                local m = A.next("scorta" .. i, 0)
                if m then comes(m, px, py, pz, 11) end
            end
            -- At a stone.
            for k = 1, 4 do
                local sx, sz = before(k)
                if (x - sx) ^ 2 + (z - sz) ^ 2 > 3.2 ^ 2 or talking then continue end
                if k ~= i then
                    if now - g.told > 8 and k ~= SOULS[i].waits then
                        g.told = now
                        T.start(p, { anima = actor(g.id, SOULS[i].who, SOULS[i].colour, "cimitero:anima_say", 16, SOULS[i].up) },
                                { { who = "anima", say = SOULS[i].wrong } }, function() end)
                    end
                    continue
                end
                if g.flame == 0 then
                    core.notice(p, "È la sua pietra! Combatti bene: la fiamma si accende da Crudele (C) in su.")
                    local m = A.next("lapide" .. k, 0)
                    if m then comes(m, px, py, pz, 9) end
                    g.told = now
                    g.flame = 0.01
                end
                -- With nobody left to fight there the flame takes all the same.
                if stile.rank(p) >= stile.C or A.over("lapide" .. k) then
                    g.flame += dt
                    if g.flame > 4 then flame_up(i, p) end
                elseif now - g.told > 12 then
                    g.told = now
                    local near = 0
                    for _, id in core.mob_ids(px, py, pz, 18, true) do if core.mob_kind(id) == "cimitero:scheletro" then near += 1 end end
                    local m = if near == 0 then A.next("lapide" .. k, 0) else nil
                    if m then comes(m, px, py, pz, 9) end
                    core.notice(p, "La fiamma trema e non prende. Colpisci, cambia arma, non farti toccare.")
                end
            end
        end
    end

    -- ---------------------------------------------------------- the gravedigger
    local bec = 0
    local met: { [number]: boolean } = {}
    local function becchino_talk(p: number)
        local a = { becchino = actor(bec, "Il Becchino", "214,190,160", "cimitero:becchino_say", 22, 1.6) }
        local function shop(): Steps
            local function sells(price: number, what: string): () -> ()
                return function()
                    if not stile.pay(p, -price) then
                        core.notice(p, `Ti servono {price} lumini. Ne hai {stile.lumi(p)}.`)
                    elseif what == "" then
                        core.heal(p, 100)
                        core.notice(p, "L'unguento brucia, poi non fa male più niente.")
                    else
                        core.take_item(p, "cimitero:pala", 1)           -- the same one, with an edge on it
                        core.give_item(p, what, 1)
                    end
                end
            end
            return { { who = "becchino", say = `Pago e mi faccio pagare in lumini. Ne hai {stile.lumi(p)}.` },
                { ask = {
                    { "Unguento per le ferite (10 lumini)", { { run = sells(10, "") } } },
                    { "Pala affilata (25 lumini)", { { run = sells(25, "cimitero:pala_affilata") } } },
                    { "Niente, grazie.", {} },
                } } }
        end
        local n = brought()
        local steps: Steps
        if not met[p] and n == 0 then
            steps = {
                { who = "becchino", say = "Attento a dove metti i piedi. Quella l'ho appena scavata e non so per chi." },
                { who = "becchino", say = "Io scavo, loro escono, io riscavo. È un mestiere sicuro." },
                { ask = {
                    { "Cos'è successo qui?", {
                        { who = "becchino", say = "Un botto. Il cielo si è crepato come un piatto. Ne ho seppelliti tanti in una volta sola, e le lapidi del viale si sono mescolate." },
                        { who = "becchino", say = "Adesso quattro anime stanno sotto il nome di un altro. E un'anima col nome sbagliato non dorme: gira." } } },
                    { "Ho visto una sposa.", {
                        { who = "becchino", say = "Tu non hai visto nessuna sposa. E lei non ha visto te. Conviene a tutti e due." },
                        { who = "becchino", say = "Se vuoi il suo nome, chiedilo alle anime del viale. A me l'ha detto una volta sola, e piangeva." } } },
                } },
                { who = "becchino", say = "Leggi le pietre, ascolta chi erano, e riportali a casa. I cadaveri di queste parti non gradiranno." },
                { who = "becchino", say = "Quella è la mia pala. Tienila: dal lato piatto è un attrezzo, dall'altro è un argomento." },
                { who = "becchino", say = "E se vedi terra smossa di fresco, scava. Qui c'è chi seppellisce le cose al posto delle persone.",
                  run = function(s: T.Scene)
                      for _, q in T.with(s) do
                          if core.bag_count(q, "cimitero:pala") + core.bag_count(q, "cimitero:pala_affilata") + core.bag_count(q, "cimitero:promessa") == 0 then core.give_item(q, "cimitero:pala", 1) end
                          met[q] = true
                      end
                  end },
            }
        elseif n < 4 then
            steps = { { who = "becchino", say = if n == 0 then "Il viale è là. Quattro pietre bianche col braciere davanti, due per lato."
                else `{n} su quattro. Dormono già meglio, si sente dal silenzio.` },
                { ask = { { "Cosa vendi?", shop() }, { "Vado.", {} } } } }
        else
            core.storage_set("lapidi:dette", "1")
            steps = {
                { who = "becchino", say = "Quattro su quattro. Era un pezzo che non sentivo il viale respirare." },
                { who = "becchino", say = "Lisandra, dunque. Adesso lo sai anche tu. Vedi di usarlo con garbo: è l'unica cosa intera che le resta." },
                { ask = { { "Cosa vendi?", shop() }, { "Grazie.", {} } } },
            }
        end
        T.start(p, a, steps, function() end)
    end

    local worked = -1
    local function becchino_moves()
        local hx, hz = L.BECCHINO.x + 0.5, L.BECCHINO.z + 0.5
        if bec == 0 or core.mob_pos(bec) == nil then
            bec = 0
            for _, p in core.players() do
                local x, _, z = core.player_pos(p)
                if x and (x - hx) ^ 2 + (z - hz) ^ 2 < 70 * 70 then
                    bec = core.spawn_mob("cimitero:becchino", hx, G + 1, hz)
                    if bec ~= 0 then
                        core.mob_undying(bec)
                        stile.spared[bec] = true
                        worked = -1
                    end
                    break
                end
            end
            return
        end
        local bx, _, bz = core.mob_pos(bec)
        if bx and (bx - hx) ^ 2 + (bz - hz) ^ 2 > 1 then
            core.mob_goto(bec, hx // 1, G + 1, hz // 1)   -- pushed off by a blow: back to work
            return
        end
        -- Digs, until somebody comes up: then he leans on it and looks at them.
        local near: number? = nil
        for _, p in core.players() do
            local x, _, z = core.player_pos(p)
            if x and (x - hx) ^ 2 + (z - hz) ^ 2 < 6 * 6 then near = p end
        end
        local w = if near then 1 else 0
        if w ~= worked then
            worked = w
            core.mob_act(bec, if near then "" else "dig", "cimitero:pala")
        end
        if near and T.of(near) == nil then
            local x, _, z = core.player_pos(near)
            if x then core.mob_face(bec, x, z :: number) end
        elseif near == nil then
            core.mob_face(bec, hx - 2, hz + 7)
        end
    end

    signs.over(function() return bec end, 1.95, function(p: number): signs.Sign
        local n = brought()
        if n == 4 then return if core.storage_get("lapidi:dette") == "1" or core.storage_get("campana") == "1" then nil else "next" end
        return if n == 0 and not met[p] then "new" else nil
    end)
    for i, g in souls do
        signs.over(function() return g.id end, 1.95, function(): signs.Sign return if g.follows == nil and g.rising == nil and not lit(i) then "next" else nil end)
    end
    core.event.on("core:used_mob", function(ev)
        local p, id = ev.player :: number, ev.target :: number
        if T.of(p) or foes.count(p, 10) > 0 then return end       -- not with the dead at one's throat
        if id == bec then return becchino_talk(p) end
        for i, g in souls do
            if g.id == id and g.rising == nil and not lit(i) then return talk_to(p, i) end
        end
    end)

    core.event.on("core:used", function(ev)
        if ev.id ~= B.stele then return end
        ev.cancel = true
        for i, g in L.GRAVES do
            if AX + g.u == ev.x and g.z + 1 == ev.z then core.notice(ev.player :: number, EPITAPHS[i]) end
        end
    end)
    core.event.on("core:net_message", function(ev) T.heard(ev.player :: number, ev.text :: string) end)

    -- For trying it out: /cimitero, and what it says.
    core.command("cimitero", "-- becchino | anima N | lapide N | pace N | novelli, prefiche, portatori, cerimoniere, campanaro, velo, ombra, vetrata, orologiaio | lisandra N | anello | borgo N | duomo N | celebrante N | spada | falce | guanto | allagata | nemici | capo: to the gravedigger, a soul, a stone; a soul going up from its stone, to look at; one of the companies, there; the bride, from her N-th time on (4: her name); the ring to take to her; the village that stands still (2: with its bridge; 3: with nobody left at the clock); the way to the Celebrante's cathedral, from its N-th rock on; the Celebrante, from his N-th part on; to where the sword is; the scythe; the glove, yours; the flooded crypt, before the bride's veil; all the dead on their feet again; the mission over again, and they too", "admin")
    core.event.on("core:command", function(ev)
        if ev.name ~= "cimitero" then return end
        local p = ev.player :: number
        local what, n = string.match(ev.args :: string, "^(%a+)%s*(%d*)$")
        local i = math.clamp(tonumber(n or "") or 1, 1, 4)
        if what == "becchino" then
            core.player_place(p, L.BECCHINO.x - 2.5, G + 1, L.BECCHINO.z + 0.5, 1, 0, 0)
        elseif what == "anima" or what == "lapide" then
            local x, z = before(if what == "anima" then SOULS[i].waits else i)
            core.player_place(p, x, G + 1, z - 3, 0, -0.1, 1)
        elseif what == "pace" then
            -- Only to look at: nothing is counted, and the soul is back where it waits.
            local g = souls[i]
            local x, z = before(i)
            z -= 1.8                                  -- clear of the one that waits there
            if g.rising then return end
            if g.id == 0 then g.id = core.spawn_mob("cimitero:" .. SOULS[i].kind, x, G + 1, z) end
            if g.id == 0 then return end
            core.mob_undying(g.id)
            stile.spared[g.id] = true
            core.mob_place(g.id, x, G + 1, z)
            core.player_place(p, x + (if L.GRAVES[i].u < 0 then 2.6 else -2.6), G + 1, z - 1.6, if L.GRAVES[i].u < 0 then -1 else 1, 0, 0.6)
            core.mob_face(g.id, x, z - 4)
            duello.spares(p, rise.GONE + 2)
            rises(g)
        elseif what == "novelli" or what == "prefiche" or what == "portatori" or what == "cerimoniere" or what == "campanaro" or what == "velo" or what == "ombra" or what == "vetrata" or what == "orologiaio" then
            local x, y, z = core.player_pos(p)
            local a, _, c = core.player_look(p)
            if x and y and z then core.event.emit("cimitero:compagnia", { name = what :: string, x = x + (a or 0) * 8, y = y, z = z + (c or 1) * 8 }) end
        elseif what == "lisandra" then
            core.event.emit("cimitero:lisandra", { souls = ({ 9, 6, 3, 0 })[i] })
            core.player_place(p, L.CORTE.x, G + 1, L.CORTE.z - 19, 0, 0, 1)
        elseif what == "anello" then
            core.event.emit("cimitero:lisandra", { souls = -2 })
            core.storage_set("fede", "")
            core.give_item(p, "wasteland:fede", 1)
            core.player_place(p, L.CORTE.x, G + 1, L.CORTE.z + 6, 0, 0, 1)
        elseif what == "celebrante" then
            core.event.emit("cimitero:celebrante", { part = math.min(i, 3) })
            core.event.emit("cimitero:va_al_duomo", { player = p })
        elseif what == "duomo" then
            core.event.emit("cimitero:duomo", { part = i })
            core.event.emit("cimitero:va_al_duomo", { player = p })
        elseif what == "borgo" then
            core.event.emit("cimitero:borgo", { part = math.min(i, 3) })
            core.event.emit("cimitero:va_al_borgo", { player = p })
        elseif what == "falce" then
            core.give_item(p, "cimitero:falce", 1)
        elseif what == "allagata" then
            core.take_item(p, "cimitero:velo_sposa", 1)
            core.player_place(p, L.AX + 0.5, L.VELO.y, 138.5, 0, 0, -1)
        elseif what == "guanto" then
            core.give_item(p, "cimitero:guanto", 1)
        elseif what == "spada" then
            core.player_place(p, L.SPADA.x + 0.5, G + 1, L.SPADA.z - 6, 0, 0, 1)
        elseif what == "nemici" then
            local left = A.remain()
            A.again()
            core.chat(p, `Ne restavano {left}. Adesso sono di nuovo in piedi tutti e {A.remain()}.`)
        elseif what == "capo" then
            A.again()
            unfound()
            for _, what_ in { "promessa", "guanto", "pala_affilata", "falce", "chiave" } do core.take_item(p, "cimitero:" .. what_, 1) end
            if core.bag_count(p, "cimitero:pala") == 0 then core.give_item(p, "cimitero:pala", 1) end
            for k = 1, 4 do
                core.storage_set("lapidi:" .. k, "")
                core.set_block(({ brazier(k) })[1], G + 1, L.GRAVES[k].z - 2, B.braciere)
                souls[k].flame = 0
            end
            core.storage_set("lapidi:dette", "")
            core.storage_set("anime", "0")
            core.take_item(p, "cimitero:velo_sposa", 1)
            core.event.emit("cimitero:celebrante", { part = 0 })
            core.event.emit("cimitero:duomo", { part = 0 })
            core.event.emit("cimitero:borgo", { part = 0 })
            core.event.emit("cimitero:lisandra", { souls = -1 })
            table.clear(met)
        else
            core.chat(p, "/cimitero becchino | anima N | lapide N | novelli | prefiche | portatori | cerimoniere | campanaro | velo | ombra | vetrata | orologiaio | lisandra N | anello | borgo N | duomo N | celebrante N | spada | falce | guanto | allagata | nemici | capo")
        end
    end)

    local ticks = 0
    core.event.on("core:tick", function(ev)
        now += ev.dt
        T.tick()
        souls_move(ev.dt)
        ticks += 1
        if ticks % 10 == 0 then becchino_moves() end
        -- A place made anew has its braziers spent: those already won are lit again.
        if ticks % 40 == 0 then
            for i = 1, 4 do
                local x, y, z = brazier(i)
                if lit(i) and core.get_block(x, y, z) == B.braciere then core.set_block(x, y, z, B.braciere_acceso) end
            end
        end
    end)
end
