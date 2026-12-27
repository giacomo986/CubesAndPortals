--!strict
-- What there is to do in the wasteland, for the bar on the screen
-- (missioni.luau): read from what the others keep.
local M = require("./missioni")
type Task = M.Task
local function is(key: string): boolean return core.storage_get(key) == "1" end
local HUNT = {
    "Sali sul buggy e corri oltre la chiesetta: esce lui. Un arpione in ognuna delle sue quattro cisterne.",
    "Tobia gli sale sul dorso e si fa colpire. Tieni i bracci lontani dalle sue copie, con l'arpione.",
    "Ti insegue: portalo nella gola. Quando resta incastrato, tre strappi al cuore.",
}
local function race(): Task
    local hint = if not is("gara") then "Al vecchio autodromo, a sinistra della strada dopo la chiesetta: due giri contro tre uguali. Parla con chi dà il via."
        elseif core.storage_get("gara_coppa") == "2" then "Resta la coppa d'oro. Chi dà il via, all'autodromo, è già in ansia."
        else "Adesso c'è la coppa d'argento: più bombe e più rampini. Parla con chi dà il via, all'autodromo."
    return { title = "Il Gran Premio dei Moltiplicati", hint = hint, done = false, side = true }
end
local function story(p: number): { Task }
    local n = 0
    for i = 1, 4 do if is("invitato:" .. i) then n += 1 end end
    local caught, calm, harpoons = is("tobia_preso"), is("tobia"), tonumber(core.storage_get("arpioni")) or 0
    local act, part = core.storage_get("atto2_w"), math.clamp(tonumber(core.storage_get("divora_parte")) or 1, 1, 3)
    local torn = select(2, string.gsub(core.storage_get("divora_cisterne") or "", "%d+", ""))
    local veil = core.bag_count(p, "cimitero:velo_sposa") > 0
    return {
        { title = "La lista dei passeggeri", hint = "È nell'autobus mezzo sepolto, a sinistra della strada.", done = is("lista") or n == 4 },
        { title = "Quattro dispersi", hint = "Ascoltali nei rottami lungo la strada e chiamali per nome.", have = n, of = 4, done = n == 4 },
        { title = "Un mezzo per la strada", hint = "Il Meccanico ha finito qualcosa: parlagli, all'aereo capovolto.", done = is("buggy") },
        { title = "Un signore elegante", hint = "Alla pesa dei camion, a sinistra della strada fra il forte e la chiesetta, qualcuno si sta pesando. Parlagli.", done = core.storage_get("pesa") == "fine" or is("tobia_parlato") or caught },
        { title = "Il signore della strada larga", hint = "Oltre la chiesetta, dove la strada si allarga, qualcuno aspetta accanto a un camion: parlagli.", done = is("tobia_parlato") or caught },
        { title = "Prendi Tobia", hint = "È sulla strada larga, più avanti, e non si ferma. Raggiungilo con il buggy: un arpione in ognuno dei tre anelli del suo carrozzone.", have = math.min(harpoons, 3), of = 3, done = caught },
        { title = "Il velo di Lisandra", hint = if veil then "Tobia è legato nella chiesetta. Adesso mostragli il velo: clic destro." else "Tobia è preso ma ride ancora. Il velo è nella cripta allagata del cimitero.", done = calm },
        { title = "Il talento di Tobia", hint = "Parlagli, nella chiesetta: ha un'idea, e un solo mestiere.", done = act == "1" or act == "fine" },
        { title = "Il Divoratore di strade", hint = HUNT[part], have = if part == 1 then torn else nil, of = if part == 1 then 4 else nil, done = act == "fine" },
        { title = "L'anello per Lisandra", hint = "Riportalo a lei, nella corte dietro l'altare del cimitero.", done = calm and core.bag_count(p, "wasteland:fede") == 0 },
        if is("buggy") then race() else nil,
    } :: { Task }
end
M.start("wasteland", "Le missioni della wasteland", function(p)
    local list: { Task } = { { title = "La strada tace", hint = "Il Divoratore non c'è più e il petrolio è tornato. Tobia resta qui, uno solo." } }
    for _, t in story(p) do
        if not t.done and not t.side then
            list[1] = t
            break
        end
    end
    if is("buggy") and core.storage_get("gara_coppa") ~= "3" then table.insert(list, race()) end
    return list
end, story)
return nil
