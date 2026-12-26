--!strict
-- Il Borgo Fermo: the bride's village, torn off its hill by the fracture and
-- stopped at seven past eleven by the first crack: all that happened there
-- happened with the clock already still, her answer too. As long as that
-- minute does not pass, the Celebrante's candles do not burn down: before he
-- can be put out, somebody has to go there and start the clock.
--
-- One comes in by the arch at the end of the court of the wedding, once
-- Lisandra has her ring (archi.luau): it is seen through, and walked through. Islands in the void (layout.luau, L.BORGO): the shops, the priest's
-- house, the bride's own, and past them the square with the clock, whose
-- bridge is not there until the others are quiet. Three kinds of enemies that
-- are nowhere else, each with a rule of its own: ombra, vetrata, orologiaio.
--
-- And what happened, told by those who were there: five echoes of that day,
-- which are lived again by whoever walks into them, and three souls with
-- something left to do -- the true priest and his torn pages, the postwoman
-- and her four letters, the notary and a report that does not add up. What
-- each of them knows changes something: weaker vows for the Celebrante, a
-- letter for the bride, a sturdier heart.
--
-- vuoto.luau is this on a player's machine.
local L = require("./layout")
local A = require("./conta")
local K = require("./compagnia")
local C = require("./cose")
local T = require("./talk")
local F = require("./faces")
local rise = require("./rise")
local signs = require("./segni")
type Steps = { T.Step }
local M = {}

local P = L.BORGO
local AX, G = L.AX, L.G
local now = 0.0

for _, k in { "anima_prete", "anima_postina", "anima_notaio" } do
    core.register_mob("cimitero:" .. k, core.register_model("cimitero:" .. k, k .. ".gltf"), 20, 3.2, "worker", 0, 1, 1)
end
for _, k in { "eco_sposa", "eco_sposo", "lancetta_ore", "lancetta_minuti", "foglio", "busta" } do K.model(k) end

-- Who waits, and where: each place by itself, then two of them together, and all of them before the clock.
A.meets("borgo_botteghe", { { 0, "ombra" }, { 0, "ombra", "ombra" } })
A.meets("borgo_canonica", { { 0, "vetrata" }, { 0, "vetrata", "ombra" } })
A.meets("borgo_casa", { { 0, "orologiaio" }, { 0, "orologiaio", "ombra" } })
A.meets("borgo_piazza", { { 0, "vetrata", "ombra" }, { 0, "orologiaio", "ombra", "ombra" }, { 0, "orologiaio", "vetrata" } })
local TITLES: { [string]: { string } } = {
    ombra = { "L'Ombra", "Fa quello che hai fatto tu, un attimo dopo" }, vetrata = { "La Vetrata", "Le regole cambiano, dove cade la sua luce" },
    orologiaio = { "L'Orologiaio", "Il tempo è suo, finché batte" },
}

local function is(key: string): boolean return core.storage_get("borgo:" .. key) == "1" end
local function mark(key: string, v: string?) core.storage_set("borgo:" .. key, v or "1") end
local function count(key: string, most: number): number
    local n = 0
    for i = 1, most do if is(key .. i) then n += 1 end end
    return n
end
local function notes(p: number, ...: any) core.net.send(p, "nozze\t" .. table.concat({ ... }, "\t")) end
local function open(): boolean return core.storage_get("fede") == "1" and core.storage_get("atto2") ~= "" end
local function soul_home() core.storage_set("anime", tostring((tonumber(core.storage_get("anime")) or 0) + 1)) end

local B: { [string]: number }
-- The plain boxes of layout.luau become the painted ones here, so a village already begun has them too.
local function paints()
    for _, d in P.doors do
        if core.get_block(d.x, P.y, d.z) == B.buca then core.set_block(d.x, P.y, d.z, B["buca_" .. d.who]) end
    end
end

-- What the players' machines have to know to draw it all.
local function tells(p: number)
    local pages, echoes = "", ""
    for i = 1, 3 do pages ..= if is("foglio" .. i) then "1" else "0" end
    for i = 1, 5 do echoes ..= if is("eco" .. i) then "1" else "0" end
    core.net.send(p, table.concat({ "borgo\tstato", if open() then "1" else "0", if is("orologio") then "1" else "0", pages, echoes }, "\t"))
end

-- ------------------------------------------------------------ said, one line after another
type Line = { at: number, who: string, says: string }
local saying: { [number]: { lines: { Line }, t: number } } = {}
local function says(p: number, lines: { { string } }, first: number?, every: number?)
    local all: { Line } = {}
    for i, l in lines do table.insert(all, { at = (first or 0) + (i - 1) * (every or 4), who = l[1], says = l[2] }) end
    saying[p] = { lines = all, t = 0 }
end

-- Who is close enough to hear it too, and is hearing nothing else.
local function about(p: number): { number }
    local list = { p }
    local x, y, z = core.player_pos(p)
    if x == nil or y == nil or z == nil then return list end
    for _, q in core.players() do
        local qx, qy, qz = core.player_pos(q)
        if q ~= p and qx and qy and qz and (qx - x) ^ 2 + (qy - y) ^ 2 + (qz - z) ^ 2 < 9 * 9 and not saying[q] and not T.of(q) then table.insert(list, q) end
    end
    return list
end

-- ------------------------------------------------------------ going there, and back
type Going = { t: number, x: number, y: number, z: number, lz: number, there: boolean, title: boolean }
local going: { [number]: Going } = {}
local left: { [number]: number } = {}            -- when they last came through: not back at once
local function sends(p: number, x: number, y: number, z: number, lz: number, title: boolean)
    if going[p] then return end
    going[p] = { t = 0, x = x, y = y, z = z, lz = lz, there = false, title = title }
    notes(p, "buio", 1)
    K.duello.spares(p, 4)
    local ax, ay, az = core.player_pos(p)
    if ax and ay and az then core.play_sound("cimitero:borgo_strappo", ax, ay + 1, az) end
end
M.open = open
function M.enters(p: number) sends(p, P.enter.x, P.y, P.enter.z, 1, true) end
local function travels(p: number, g: Going, dt: number)
    local was = g.t
    g.t += dt
    if g.t < 0.7 then return end
    if g.there then
        if g.t > 2.6 then                             -- the rest of it has the time to arrive in the dark
            going[p] = nil
            left[p] = now
            notes(p, "buio", 0)
            tells(p)
            if g.title then notes(p, "titolo", "Il Borgo Fermo", "Le undici e sette, da allora") end
        end
        return
    end
    -- Again and again, until there is a floor to be put on.
    if was < 0.7 or was // 0.4 ~= g.t // 0.4 then core.player_place(p, g.x, g.y + 0.05, g.z, if g.lz == 0 then -1 else 0, 0, g.lz) end
    local under = core.get_block(g.x // 1, g.y - 1, g.z // 1)
    if g.t > 1.1 and under and core.node_solid(under) then
        core.player_place(p, g.x, g.y + 0.05, g.z, if g.lz == 0 then -1 else 0, 0, g.lz)
        g.there, g.t = true, 0.7
        core.net.send(p, if g.lz == 0 then "gira\t-90" else "gira\t180")
    elseif g.t > 12 then g.there, g.t = true, 0.7 end
end

-- ------------------------------------------------------------ who waits there
local function island(x: number, z: number): string?
    for name, o in P.islands do
        if ((math.abs(x - AX - o.u) / o.rx) ^ o.p + (math.abs(z - o.z) / o.rz) ^ o.p) < 0.92 then return name end
    end
    return nil
end
local quiet: { [number]: number } = {}
local function calls(p: number, x: number, y: number, z: number, dt: number)
    local name = island(x, z)
    if name == nil or name == "soglia" or T.of(p) or going[p] or math.abs(y - P.y) > 3 or K.F.count(p, 34) > 0 then
        quiet[p] = 1.6
        return
    end
    quiet[p] = (quiet[p] or 1.6) - dt
    if quiet[p] > 0 then return end
    local m = A.next("borgo_" .. name, 0)
    if m == nil then return end
    local o = P.islands[name]
    local k = 0
    quiet[p] = 3
    A.brings(m, function(what)
        k += 1
        for try = 0, 15 do
            -- On the far side of the place, as they see it.
            local a = math.atan2(o.z - z, AX + o.u - x) + (k // 2) * (if k % 2 == 0 then 0.9 else -0.9) + (try // 2) * (if try % 2 == 0 then 0.4 else -0.4)
            for _, r in { 7.5, 5.5 } do
                local ax, az = x + math.cos(a) * r, z + math.sin(a) * r
                if island(ax, az) ~= name then continue end
                local h = K.floor(ax, P.y, az)
                if h == nil or math.abs(h - P.y) > 0.6 then continue end
                local add = (require("./" .. what) :: any).add
                if add(ax, h, az) then
                    if not is("visto_" .. what) then
                        mark("visto_" .. what)
                        notes(p, "titolo", TITLES[what][1], TITLES[what][2])
                    end
                    return true
                end
            end
        end
        return false
    end)
end

-- ------------------------------------------------------------ the bridge to the square, and the clock
local laid, laid_t = 0, 0.0
local function bridge(dt: number)
    if not is("ponte") then
        if A.over("borgo_botteghe") and A.over("borgo_canonica") and A.over("borgo_casa") then
            for _, p in core.players() do
                local x, _, z = core.player_pos(p)
                if x and z and L.in_borgo(z) then
                    mark("ponte")
                    laid = 0
                    core.notice(p, "Oltre il pozzo le pietre si rimettono in fila: adesso c'è un ponte per la piazza dell'orologio.")
                    break
                end
            end
        end
        return
    end
    laid_t -= dt
    if laid_t > 0 then return end
    laid_t = 0.16
    if laid < #L.PONTE then
        laid += 1
        local c = L.PONTE[laid]
        if core.get_block(c[1], c[2], c[3]) == 0 then
            core.set_block(c[1], c[2], c[3], B.ciottoli)
            if laid % 6 == 1 then
                core.play_sound("cimitero:borgo_ponte", c[1], c[2] + 1, c[3])
                C.burst("polvere", c[1] + 0.5, c[2], c[3] + 0.5)
            end
        end
    else
        laid, laid_t = 0, 8           -- looked over now and then: a place made anew has none
    end
end

local striking = -1.0
local by = 0
local function clock_goes(dt: number)
    if striking < 0 then return end
    local was = striking
    striking += dt
    local function at(t: number): boolean return was < t and striking >= t end
    local p = by
    if at(3.0) then
        for _, q in core.players() do notes(q, "titolo", "Le undici e otto", "Il minuto è passato") end
    elseif at(7.4) then says(p, { { "Lisandra", "L'ho sentito. Fin qui." }, { "Lisandra", "Il minuto è passato. Adesso anche le sue candele si consumano. Sta scappando: si porta via una chiesa intera." } })
    elseif at(21) then
        striking = -1
        for _, q in core.players() do core.notice(q, "Il portale per tornare è dove sei arrivato.") end
    elseif at(15.6) then
        if core.storage_get("atto2") == "borgo" then
            core.storage_set("atto2", "1")
            core.play_sound("cimitero:celebrante_voto", P.enter.x, P.y + 4, 1120)
            core.notice(p, "Nella cattedrale, in una navata laterale, si è aperto un arco. Dall'altra parte qualcuno legge a voce alta.")
        end
    end
end
local function pulls(p: number)
    if is("orologio") then
        core.notice(p, "Batte. Non in orario, ma batte.")
    elseif not A.over("borgo_piazza") or K.F.count(p, 30) > 0 then
        core.notice(p, "Il meccanismo non cede: qualcuno, nella piazza, gli sta ancora facendo la guardia.")
    else
        mark("orologio")
        striking, by = 0, p
        K.duello.spares(p, 6)
        core.play_sound("cimitero:borgo_orologio", P.clock.x, P.y + 3, P.clock.z - 3)
        core.net.send(0, "borgo\torologio")
        K.stile.pay(p, 30)
        for _, q in core.players() do tells(q) end
    end
end

-- ------------------------------------------------------------ that day, again
local ECHOES: { { lines: { { string } }, long: number } } = {
    { long = 19, lines = {
        { "Tobia", "Rido perché sono contento. Rido, e non riesco a smettere." }, { "Lisandra", "Allora ridi forte, così ti sento anche dall'altare." },
        { "Tobia", "L'orologio è fermo, e Dario ha scordato gli anelli alla locanda. Due ore, contate da me, e sono qui." }, { "Lisandra", "Due ore. Io non mi muovo." } } },
    { long = 19, lines = {
        { "Don Celso", "Il cielo si è crepato, e l'orologio si è fermato. E qui, chi ha acceso tutte queste candele?" }, { "Una voce", "Stavo chiuso di là. La crepa mi ha aperto. Adesso mi serve una faccia." },
        { "Don Celso", "Il messale no! Quello non lo avrai!" }, { "Una voce", "Le parole le ho. Le leggo da qui, dalla carta assorbente." } } },
    { long = 15, lines = {
        { "Il Celebrante", ".erpmes eledef itresse id ottemorP" }, { "Lisandra", "Che voce strana. Non capisco una parola." }, { "Il Celebrante", "Rispondi, figlia. Ne basta una." } } },
    { long = 15, lines = {
        { "Lisandra", "Sì." }, { "Gli invitati", "L'orologio! È ancora fermo!" }, { "Lisandra", "Tobia. Non tornare. Resta sulla strada." } } },
    { long = 19, lines = {
        { "La Morte", "Una firma sola. Di solito gli sposi sono due." }, { "Lisandra", "Firmo per tutti e due, così non ci prendi nessuno dei due. Lui non lo deve sapere." },
        { "La Morte", "Anime perse, in cambio di tempo. Le conto io. So aspettare." }, { "Lisandra", "Conta." } } },
}
local heard: { [number]: { [number]: number } } = {}        -- when each of them last saw it
local function relives(p: number, x: number, y: number, z: number)
    if math.abs(y - P.y) > 2.5 then return end
    local mine = heard[p]
    if mine == nil then
        mine = {}
        heard[p] = mine
    end
    for i, e in P.echoes do
        local d = (x - e.x) ^ 2 + (z - e.z) ^ 2
        if d > 3 * 3 or now < (mine[i] or 0) or saying[p] or T.of(p) or K.F.count(p, 18) > 0 then continue end
        local all = about(p)
        for _, q in all do
            heard[q] = heard[q] or {}
            heard[q][i] = now + ECHOES[i].long + 25
            core.net.send(q, `borgo\teco\t{i}\t{ECHOES[i].long}`)
            says(q, ECHOES[i].lines, 1.4, 4.1)
        end
        core.play_sound("cimitero:borgo_ricordo", e.x, P.y + 1, e.z)
        if not is("eco" .. i) then
            mark("eco" .. i)
            local n = count("eco", 5)
            for _, q in all do
                tells(q)
                core.notice(q, `Un ricordo di quel giorno: {n} su 5.`)
            end
        end
        return
    end
end

-- ------------------------------------------------------------ the three who stayed
type Soul = { kind: string, key: string, who: string, colour: string, x: number, z: number, look: { number }, clip: string, up: number, id: number, rising: number?, x0: number, y0: number, z0: number, by: { number }, after: (number) -> () }
local souls: { [string]: Soul } = {
    celso = { kind = "anima_prete", key = "celso_pace", who = "Don Celso", colour = "255,217,160", x = P.celso.x, z = P.celso.z, look = { 6, 0 }, clip = "attesa", up = 1.5, id = 0, x0 = 0, y0 = 0, z0 = 0, by = {},
              after = function(p) core.notice(p, "Le promesse dette per dritto pesano di più: adesso i voti del Celebrante partono già incrinati.") end },
    ada = { kind = "anima_postina", key = "ada_pace", who = "Ada, la postina", colour = "184,255,217", x = P.ada.x, z = P.ada.z, look = { -4, -4 }, clip = "attesa", up = 1.45, id = 0, x0 = 0, y0 = 0, z0 = 0, by = {},
            after = function(p)
                K.stile.pay(p, 20)
                core.notice(p, "La posta di quel giorno è arrivata tutta. Quello che c'era nell'ultima lettera, Lisandra non lo sa ancora.")
            end },
    notaio = { kind = "anima_notaio", key = "notaio_pace", who = "Il notaio", colour = "217,200,255", x = P.notaio.x, z = P.notaio.z, look = { 0, -5 }, clip = "firma", up = 1.5, id = 0, x0 = 0, y0 = 0, z0 = 0, by = {},
               after = function(p) core.notice(p, "Chi sa come sono andate le cose regge meglio i colpi: hai due cuori in più.") end },
}
local function goes_home(s: Soul, all: { number })
    local x, y, z = core.mob_pos(s.id)
    if x == nil or y == nil or z == nil or s.rising then return end
    mark(s.key)
    soul_home()
    s.rising, s.x0, s.y0, s.z0, s.by = 0, x, y, z, all
    core.mob_place(s.id, x, y, z)
    core.mob_act(s.id, "pace")
    core.play_sound("cimitero:ascesa", x, y + 2, z)
    for _, q in all do K.duello.spares(q, rise.GONE + 2) end
    core.net.send(0, string.format("ascende\t%d\t%.2f\t%.2f\t%.2f", s.id, x, y, z))
end
local function souls_go(dt: number)
    for _, s in souls do
        if s.rising then
            local was = s.rising
            s.rising = was + dt
            if was < rise.RISES and s.rising >= rise.RISES then core.mob_act(s.id, "ascesa") end
            core.mob_place(s.id, s.x0, s.y0 + rise.up(s.rising), s.z0)
            if was < rise.GONE and s.rising >= rise.GONE then for _, p in core.players() do core.mob_unseen(s.id, p) end end
            if s.rising >= rise.GONE + 1 then
                K.stile.spared[s.id] = nil
                core.mob_remove(s.id)
                s.id, s.rising = 0, nil
                for _, q in s.by do s.after(q) end
            end
            continue
        end
        if s.id ~= 0 then
            local x, _, z = core.mob_pos(s.id)
            if x == nil or z == nil then s.id = 0 elseif (x - s.x) ^ 2 + (z - s.z) ^ 2 > 0.3 then core.mob_place(s.id, s.x, P.y, s.z) end
            continue
        end
        if is(s.key) then continue end
        for _, p in core.players() do
            local x, _, z = core.player_pos(p)
            if x == nil or z == nil or (x - s.x) ^ 2 + (z - s.z) ^ 2 > 50 * 50 or going[p] then continue end
            local under = core.get_block(s.x // 1, P.y - 1, s.z // 1)
            if under == nil or not core.node_solid(under) then break end
            s.id = core.spawn_mob("cimitero:" .. s.kind, s.x, P.y, s.z)
            if s.id ~= 0 then
                core.mob_undying(s.id)
                K.stile.spared[s.id] = true
                core.mob_act(s.id, s.clip)
                core.mob_face(s.id, s.x + s.look[1], s.z + s.look[2])
            end
            break
        end
    end
end
local function talks(p: number, s: Soul, steps: Steps, done: (({ number }) -> ())?)
    core.mob_act(s.id, "")
    T.start(p, { anima = { id = s.id, name = s.who, colour = s.colour, voice = "cimitero:anima_say", beat = 16, up = s.up, face = F.new(s.id) } }, steps, function(heard_, whole)
        if s.rising == nil then
            core.mob_act(s.id, s.clip)
            core.mob_face(s.id, s.x + s.look[1], s.z + s.look[2])
        end
        if whole and done then done(T.with(heard_)) end
    end)
end
local function line(text: string): T.Step return { who = "anima", say = text } end

local function celso(p: number)
    local s = souls.celso
    local n = count("foglio", 3)
    if n == 3 then
        return talks(p, s, {
            line("Tutti e tre. Dammi qui, che ho aspettato abbastanza."),
            line("«Prometto di esserti fedele sempre.» Vedi? Comincia da «prometto». Si comincia sempre da lì."),
            line("Quando sente il principio, la fine non gli regge più. Diglielo tu: io le gambe le ho lasciate nella cera."),
        }, function(all) goes_home(s, all) end)
    elseif is("celso") then
        return talks(p, s, { line(if n == 0 then "I tre fogli sono finiti sugli scogli attorno al borgo. Guarda dove brilla, e salta." else `Ne hai {n} su tre. Gli altri brillano ancora, là fuori.`) })
    end
    talks(p, s, {
        line("Vieni pure vicino. Non scotta più da un pezzo."),
        line("Sono don Celso. Dovevo sposarli io, quei due. Mi ero scaldato le mani apposta."),
        { ask = {
            { "E la messa chi l'ha detta?", {
                line("Uno fatto di candele. È uscito dalla crepa, che l'orologio si era appena fermato: prima stava chiuso di là."),
                line("Mi ha murato qui dentro e si è messo la mia stola."),
                line("Il messale però non l'ha avuto: i fogli del rito li ho strappati e buttati dalla finestra."),
                line("Gli è rimasta la carta assorbente, quella che si preme sull'inchiostro. C'è scritto tutto, ma allo specchio."),
                line("Per questo le promesse le dice dalla fine al principio. Legge quello che vede."),
            } },
            { "Ti tiro fuori di lì.", { line("Con quello che hai in mano? No. Questa cera la scioglie solo una messa detta per dritto.") } },
        } },
        { who = "anima", say = "Riportami i tre fogli. Il vento li ha posati sugli scogli attorno al borgo.", run = function() mark("celso") end },
    })
end

local LETTERS = {
    { to = "sarta", clue = "«Alla persona che cuce con la luce accesa fino a tardi.»", reads = {
        { "La lettera", "Norina, un abito Lisandra se l'è già preso da sola. Quello vero, bianco, viene lei a ritirarlo. Mi raccomando le maniche." },
        { "La lettera", "È passato un prete nuovo, a chiedere a che ora esce la sposa. Aveva le mani fredde." } } },
    { to = "fabbro", clue = "«A chi fa cantare il ferro.»", reads = {
        { "La lettera", "Anselmo, il cancello andava bene così, che cigolava. Si sentiva chi entrava." },
        { "La lettera", "Adesso non cigola più: il cielo si è crepato, e si è fermato tutto. In chiesa ci sono dodici candele nuove. Don Celso." } } },
    { to = "campanaro", clue = "«A chi tira la corda quando c'è festa.»", reads = {
        { "La lettera", "Ulisse, l'orologio è fermo. Quando torniamo con gli anelli tu suona a festa, qualunque ora faccia." },
        { "La lettera", "Se non mi vedi arrivare, suona più forte: sono sulla strada e ho bisogno di sapere dove andare. Dario." } } },
    { to = "sposa", clue = "«Alla sposa.» La sua è la casa rosa, oltre le pietre.", reads = {
        { "La lettera", "Lisandra, per gli anelli non vado solo. Una parte degli invitati viene con me: dicono che sennò mi perdo." },
        { "La lettera", "Due ore, non una di più. Se il prete arriva prima di me, fallo aspettare. Sto già ridendo. Tobia." } } },
}
local BOXES: { [string]: string } = {
    sarta = "Una cassetta delle lettere. Sopra c'è dipinto un ago col filo.", fabbro = "Una cassetta delle lettere. Sopra c'è dipinta un'incudine.",
    campanaro = "Una cassetta delle lettere. Sopra c'è dipinta una campana.", forno = "Una cassetta delle lettere. Sopra c'è dipinta una spiga.",
    sposa = "Una cassetta delle lettere. Sopra ci sono due iniziali, una T e una L.",
}
local BOXES_OF: { [number]: string } = {}         -- the painted ones, by their node
local function posta(): number return tonumber(core.storage_get("borgo:posta")) or 0 end
local function ada(p: number)
    local s = souls.ada
    local n = posta()
    if n >= 4 then
        return talks(p, s, {
            line("Consegnate tutte? Allora adesso so una cosa: lui non vedeva l'ora di tornare."),
            line("Era andato a prendere gli anelli con una parte degli invitati, e la strada li ha portati in un mondo a parte. Là c'era quello che mangia le carovane, e li ha inghiottiti."),
            line("Diglielo, a lei. Io porto le lettere. Le cose dette a voce no."),
        }, function(all) goes_home(s, all) end)
    elseif is("ada") then
        return talks(p, s, { line(LETTERS[n + 1].clue), line("Le cassette sono rosse, accanto alle porte. Guarda cosa c'è dipinto sopra.") })
    end
    talks(p, s, {
        line("Un minuto. Sono in ritardo di un minuto, e non so più da quanto."),
        line("Ada, la posta. Ho quattro lettere di quel giorno, e nessuno che apra."),
        { ask = {
            { "Le consegno io.", { { who = "anima", say = "Una alla volta, allora. Qui i nomi non si scrivono: ci si conosce.", run = function() mark("ada") end }, line(LETTERS[1].clue) } },
            { "Adesso no.", { line("Quando vuoi. Tanto sono sempre le undici e sette.") } },
        } },
    })
end
local function letter_box(p: number, who: string)
    local n = posta()
    if not is("ada") or n >= 4 then
        core.notice(p, BOXES[who])
        return
    end
    local l = LETTERS[n + 1]
    if l.to ~= who then
        core.notice(p, BOXES[who] .. " Non è questa.")
        return
    end
    if saying[p] then return end
    core.storage_set("borgo:posta", tostring(n + 1))
    local x, y, z = core.player_pos(p)
    if x and y and z then core.play_sound("cimitero:borgo_lettera", x, y + 1, z) end
    for _, q in about(p) do
        says(q, l.reads, 0.4, 4.2)
        K.stile.pay(q, 3)
        core.notice(q, if n + 1 < 4 then `Consegnata: {n + 1} su 4. Ada ha la prossima.` else "Consegnate tutte e quattro. Torna da Ada.")
    end
end

-- The report: the five, in the order they came.
local ORDER = { "A orologio fermo, Tobia ride sulla soglia e parte", "Dalla crepa esce la cera, e prende il prete", "Qualcuno legge al contrario", "Lei risponde, e sono ancora le undici e sette" }
local function notaio(p: number)
    local s = souls.notaio
    local n = count("eco", 5)
    if not is("notaio") then
        return talks(p, s, {
            line("Un verbale che non torna. Cinque fatti, un giorno solo, e nessuno che me li detti in fila."),
            line("Quando succede qualcosa di grosso, l'aria ne tiene l'impronta. Cammina dove luccica, e guarda."),
            { who = "anima", say = "Cinque ricordi: uno qui da lei, uno in canonica, due nella piazza, uno sullo scoglio dove sei arrivato.", run = function() mark("notaio") end },
        })
    elseif n < 5 then
        return talks(p, s, { line(`Ne hai visti {n} su cinque. Senza gli altri, l'inchiostro non prende.`) })
    end
    local asks: (number) -> Steps
    asks = function(k: number): Steps
        if k > 4 then
            return {
                line("E per ultima, la firma. Ne servivano due. Qui ce n'è una sola."),
                line("Ha firmato lei per tutti e due, e a lui non l'ha detto. Così lui rideva per la strada, e intanto pagava la sua parte."),
                line("I termini sono questi: anime perse, rimesse al loro posto. Abbastanza, o la Morte se li riprende tutti e due."),
                line("A margine: quello di cera l'ha liberato la crepa. Da allora le anime perse se le prende lui, prima che trovino la strada."),
                { who = "anima", say = "Ecco, adesso torna. Cinque fatti, in fila, e in fondo il mio timbro.", run = function() end },
            }
        end
        -- In an order of its own each time; the right one is where it falls.
        local left_ = {}
        for i = k, 4 do table.insert(left_, i) end
        if #left_ < 3 then table.insert(left_, 1, k - 1) end
        for i = #left_, 2, -1 do
            local j = math.random(i)
            left_[i], left_[j] = left_[j], left_[i]
        end
        local answers = {}
        for _, i in left_ do
            table.insert(answers, { ORDER[i], if i == k then asks(k + 1) else { line("No. L'inchiostro non prende: qualcosa viene prima, o l'abbiamo già scritto. Ricominciamo un'altra volta.") } })
        end
        return { line(if k == 1 then "Bene. Allora, da principio: cosa viene per primo?" else ({ "", "Scritto. E dopo?", "Scritto. E poi?", "Scritto. E allora?" })[k]), { ask = answers } }
    end
    local right = false
    local steps = asks(1)
    -- Only the way through ends with the seal.
    local function seals(list: Steps)
        for _, st in list do
            if (st :: any).run then st.run = function() right = true end end
            if st.ask then for _, a in st.ask do seals(a[2]) end end
        end
    end
    seals(steps)
    talks(p, s, steps, function(all) if right then goes_home(s, all) end end)
end

-- ------------------------------------------------------------ every player, every moment
local safe: { [number]: { number } } = {}
local sturdy: { [number]: boolean } = {}
local told: { [number]: number } = {}
local wind = 0.0
local inside: { [number]: boolean } = {}         -- who is in the village, however they came
local function step(p: number, dt: number)
    local g = going[p]
    if g then return travels(p, g, dt) end
    local x, y, z = core.player_pos(p)
    if x == nil or y == nil or z == nil then
        sturdy[p] = nil
        return
    end
    if sturdy[p] == nil and is("notaio_pace") then
        sturdy[p] = true
        core.player_max_health(p, 24)
    end
    local l = saying[p]
    if l then
        l.t += dt
        while #l.lines > 0 and l.t >= l.lines[1].at do
            local one = table.remove(l.lines, 1) :: Line
            notes(p, "dice", one.who, one.says)
        end
        if #l.lines == 0 then saying[p] = nil end
    end
    told[p] = (told[p] or 0) - dt
    if told[p] <= 0 and (z > 200) then
        told[p] = 2.5
        paints()
        tells(p)
    end
    if core.health(p) <= 0 then return end
    if not L.in_borgo(z) then
        inside[p] = nil
        return
    end
    if y < P.low then
        -- Off the edge: back on the last stone they stood on.
        local s = safe[p] or { P.enter.x, P.y, P.enter.z }
        core.player_place(p, s[1], s[2] + 0.05, s[3], 0, 0, 1)
        if core.health(p) > 2 then core.damage(p, 1) end
        core.net.send(p, "borgo\tcade")
        core.play_sound("cimitero:borgo_foglio", s[1], s[2], s[3])
        return
    end
    if K.duello.ground(p) then
        local under = core.get_block(x // 1, (y - 0.3) // 1, z // 1)
        if under and core.node_solid(under) and y > P.y - 1.5 then safe[p] = { x // 1 + 0.5, y, z // 1 + 0.5 } end
    end
    if not inside[p] then
        inside[p] = true
        if now - (left[p] or -9) > 3 then
            K.duello.spares(p, 2)
            notes(p, "titolo", "Il Borgo Fermo", "Le undici e sette, da allora")
        end
    end
    for i, o in P.pages do
        if not is("foglio" .. i) and (x - o.x) ^ 2 + (z - o.z) ^ 2 < 1.7 ^ 2 and math.abs(y - P.y) < 2.5 then
            mark("foglio" .. i)
            core.play_sound("cimitero:borgo_foglio", x, y + 1, z)
            tells(p)
            local n = count("foglio", 3)
            core.notice(p, if n < 3 then `Un foglio strappato da un messale: {n} su 3.` else "È il terzo foglio del rito: adesso vanno riportati a don Celso, in canonica.")
        end
    end
    relives(p, x, y, z)
    calls(p, x, y, z, dt)
end

-- What the letter in hand says, for the bar on the screen; nothing before Ada has been heard, or once they are all given.
function M.clue(): string?
    local l = LETTERS[posta() + 1]
    return if l and is("ada") then l.clue else nil
end
function M.start(nodes: { [string]: number })
    B = nodes
    for who in BOXES do BOXES_OF[B["buca_" .. who]] = who end
    for _, name in { "ombra", "vetrata", "orologiaio" } do
        local starts = (require("./" .. name) :: any).starts :: (() -> ())?
        if starts then starts() end
    end
    -- Whoever had already been sent to the Celebrante, when there was nothing in between: the clock first.
    if core.storage_get("atto2") == "1" and not is("orologio") then core.storage_set("atto2", "borgo") end
    if core.storage_get("atto2") == "borgo" and is("orologio") then core.storage_set("atto2", "1") end      -- left while it was striking
    local ready: { [string]: () -> boolean } = {
        celso = function() return count("foglio", 3) == 3 end, ada = function() return posta() >= 4 end, notaio = function() return count("eco", 5) == 5 end,
    }
    for name, s in souls do
        signs.over(function() return s.id end, 1.95, function(): signs.Sign
            if s.rising or is(s.key) then return nil end
            -- The notary has to be asked first, even by whoever has seen them all.
            return if ready[name]() and (name ~= "notaio" or is(name)) then "next" elseif is(name) then nil else "new"
        end)
    end
    core.event.on("core:used_mob", function(ev)
        local p, id = ev.player :: number, ev.target :: number
        if T.of(p) or K.F.count(p, 10) > 0 or saying[p] then return end
        for name, s in souls do
            if s.id ~= id or s.rising then continue end
            if name == "celso" then celso(p) elseif name == "ada" then ada(p) else notaio(p) end
        end
    end)
    core.event.on("core:used", function(ev)
        local p = ev.player :: number
        if ev.id == B.leva then
            ev.cancel = true
            pulls(p)
        elseif ev.id == B.buca or BOXES_OF[ev.id :: number] then
            ev.cancel = true
            for _, d in P.doors do if d.x == ev.x and d.z == ev.z then letter_box(p, d.who) end end
        elseif ev.id == B.stele and L.in_borgo(ev.z :: number) then
            ev.cancel = true
            core.notice(p, "Borgo di Lisandra. Qui sono sempre le undici e sette: chi ha fretta passi un altro giorno.")
        end
    end)
    -- From elsewhere, and for trying it: 1 the way there, 2 the shops quiet and the bridge, 3 the square quiet; 0, all of it forgotten.
    core.event.define("cimitero:borgo", { fields = { part = "number" } })
    core.event.on("cimitero:borgo", function(ev)
        local n = ev.part :: number
        for _, key in { "orologio", "ponte", "celso", "ada", "notaio", "celso_pace", "ada_pace", "notaio_pace", "lettera", "visto_ombra", "visto_vetrata", "visto_orologiaio" } do mark(key, "") end
        for i = 1, 5 do mark("eco" .. i, "") end
        for i = 1, 3 do mark("foglio" .. i, "") end
        core.storage_set("borgo:posta", "")
        table.clear(heard)
        striking = -1
        laid = 0
        for _, c in L.PONTE do if core.get_block(c[1], c[2], c[3]) == B.ciottoli then core.set_block(c[1], c[2], c[3], 0) end end
        for p in sturdy do core.player_max_health(p, 20) end
        table.clear(sturdy)
        if n > 0 then
            core.event.emit("cimitero:lisandra", { souls = -2 })
            core.storage_set("fede", "1")
            core.storage_set("atto2", "borgo")
            for _, name in { "botteghe", "canonica", "casa", "piazza" } do
                A.again_there("borgo_" .. name, n >= 2 and name ~= "piazza" or n >= 3)
            end
        end
    end)
    core.event.define("cimitero:va_al_borgo", { fields = { player = "number" } })
    core.event.on("cimitero:va_al_borgo", function(ev) M.enters(ev.player :: number) end)
    core.event.on("core:tick", function(ev)
        now += ev.dt
        for _, p in core.players() do step(p, ev.dt) end
        -- Whoever is knocked over the edge is done with.
        for _, t in K.all do
            for id in t.bodies do
                local x, y, z = core.mob_pos(id)
                if x and y and z and L.in_borgo(z) and y < P.y - 7 then
                    C.burst("anima", x, y + 2, z)
                    core.mob_hurt(id, 999, x, z)
                    for _, p in core.players() do K.stile.gain(p, 25) end
                end
            end
        end
        bridge(ev.dt)
        clock_goes(ev.dt)
        souls_go(ev.dt)
        wind -= ev.dt
        if wind <= 0 then
            wind = 6.5
            for _, p in core.players() do
                local x, y, z = core.player_pos(p)
                if x and y and z and L.in_borgo(z) then core.play_sound("cimitero:borgo_vento", x, y + 6, z) end
            end
        end
    end)
end

return M
