--!strict
-- What there is to do in the cemetery, in the order of its story, for the bar
-- on the screen (missioni.luau). Nothing is kept here: it is read from what
-- the others keep.
local M = require("./missioni")
local Borgo = require("./borgo") :: any
type Task = M.Task
local function is(key: string): boolean return core.storage_get(key) == "1" end
local function count(stem: string, n: number): number
    local c = 0
    for i = 1, n do if is(stem .. i) then c += 1 end end
    return c
end

local function story(p: number): { Task }
    local graves = count("lapidi:", 4)
    local how, act = core.storage_get("lisandra"), core.storage_get("atto2")
    local ring = core.bag_count(p, "wasteland:fede") > 0
    local calm = how == "calma"
    local given = is("fede")
    return {
        { title = "Le lapidi scambiate", hint = "Ascolta le anime del viale e riportale ognuna alla sua pietra.", have = graves, of = 4, done = graves == 4 },
        { title = "La campana delle nozze", hint = "Suonala, in cima alla torre della cattedrale: apre la porta dietro l'altare.", done = is("campana") },
        { title = "La sposa", hint = "Nella corte dietro l'altare. Libera le nove anime che le girano attorno.", done = how ~= "" },
        { title = "Il suo nome", hint = "Dille come si chiama: la sarta te l'ha lasciato scritto.", done = calm },
        { title = "L'anello di nozze", hint = "Ce l'ha Tobia, che corre lungo la strada della wasteland. Prima va preso, poi il velo.", done = ring or given },
        { title = "L'anello per Lisandra", hint = "Riportalo a lei, nella corte dietro l'altare.", done = given and act ~= "" },
        { title = "Le undici e sette", hint = "Passa sotto l'arco in fondo alla corte: fai ripartire l'orologio del borgo.", done = is("borgo:orologio") },
        { title = "I tre sigilli", hint = "Oltre l'arco nella navata laterale della cattedrale: orecchie, occhi e bocca. Batti chi li guarda, poi rompili.", have = count("duomo:sigillo", 3), of = 3, done = is("duomo:sigillo3") or act == "fine" },
        { title = "La messa del Celebrante", hint = "Nella sua cattedrale, nel vuoto. Rompi quello che lo protegge, poi spegni le dodici candele.", done = act == "fine" },
    }
end
local function sides(p: number): { Task }
    local list: { Task } = {}
    local veil = core.bag_count(p, "cimitero:velo_sposa") > 0
    local letters = tonumber(core.storage_get("borgo:posta")) or 0
    if core.storage_get("atto2") ~= "" then
        table.insert(list, { title = "I fogli di don Celso", hint = "Il vento li ha posati sugli scogli attorno al borgo.", have = count("borgo:foglio", 3), of = 3, done = is("borgo:celso_pace") })
        table.insert(list, { title = "La posta di Ada", hint = Borgo.clue() or (if letters >= 4 then "Le hai consegnate tutte: torna da Ada." else "Una lettera alla volta, alla porta giusta."), have = math.min(letters, 4), of = 4, done = is("borgo:ada_pace") })
        table.insert(list, { title = "Il verbale del notaio", hint = "Guarda i cinque ricordi di quel giorno, dove l'aria luccica.", have = count("borgo:eco", 5), of = 5, done = is("borgo:notaio_pace") })
        if letters >= 4 then table.insert(list, { title = "La lettera di Tobia", hint = "Leggila a Lisandra, nella corte.", done = is("borgo:lettera") }) end
    end
    if is("campana") then
        table.insert(list, 1, if veil then { title = "Il velo per Tobia", hint = "Tienilo: è l'unica cosa che può calmare lo sposo, nella wasteland." }
            else { title = "Il velo della sposa", hint = "È nella cripta allagata, sotto la cattedrale, in fondo all'acqua." })
    end
    table.insert(list, { title = "La terra smossa", hint = "Cerca le lanterne accese sui cumuli di terra, e scava con la pala.", have = count("scavo:", 6), of = 6, done = count("scavo:", 6) == 6 })
    return list
end

local function bar(p: number): { Task }
    local list: { Task } = {}
    for _, t in story(p) do
        if not t.done then
            table.insert(list, t)
            break
        end
    end
    if #list == 0 then table.insert(list, { title = "Non ancora", hint = "La Morte tiene qui Lisandra, e non dice perché. Una porta deve ancora bussare." }) end
    -- Of the others, those begun and those of where one is; no more than three.
    for _, t in sides(p) do
        if not t.done and #list < 4 then table.insert(list, t) end
    end
    return list
end
M.start("cimitero", "Le missioni del cimitero", bar, function(p)
    local list = story(p)
    for _, t in sides(p) do
        t.side = true
        table.insert(list, t)
    end
    return list
end)
return nil
