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
        { title = "Il signore dell'autodromo", hint = "Oltre la chiesetta, a sinistra, c'è una pista. Sulla linea di partenza qualcuno aspetta accanto a un camion: parlagli.", done = is("tobia_parlato") or caught },
        { title = "Prendi Tobia", hint = "Gira in tondo e non si ferma. Con il buggy, sulla pista: un arpione in ognuno dei tre anelli del suo carrozzone.", have = math.min(harpoons, 3), of = 3, done = caught },
        { title = "Il velo di Lisandra", hint = if veil then "Tobia è legato nella chiesetta. Adesso mostragli il velo: clic destro." else "Tobia è preso ma ride ancora. Il velo è nella cripta allagata del cimitero.", done = calm },
        { title = "Il talento di Tobia", hint = "Parlagli, nella chiesetta: ha un'idea, e un solo mestiere.", done = act == "1" or act == "fine" },
        { title = "Il Divoratore di strade", hint = HUNT[part], have = if part == 1 then torn else nil, of = if part == 1 then 4 else nil, done = act == "fine" },
        { title = "L'anello per Lisandra", hint = "Riportalo a lei, nella corte dietro l'altare del cimitero.", done = calm and core.bag_count(p, "wasteland:fede") == 0 },
    }
end
M.start("wasteland", "Le missioni della wasteland", function(p)
    for _, t in story(p) do if not t.done then return { t } end end
    return { { title = "La strada tace", hint = "Il Divoratore non c'è più e il petrolio è tornato. Tobia resta qui, uno solo." } }
end, story)
return nil
