--!strict
-- What there is to do in the Secca, for the bar on the screen (missioni.luau).
local M = require("./missioni")
type Task = M.Task
local PARTS = {
    { "Le tre catene", "Spezza le catene del faro. Ti cerca a orecchio: vai piano, e dopo due colpi cambia posto. Credi solo alla voce di Vela." },
    { "Sulla sua schiena", "Accosta alla coda e lancia i rampini. Poi fino alla testa, da un riparo all'altro, e su per il faro a spegnerlo." },
    { "Il buio", "Adesso caccia a orecchio: vai piano. Quando Vela urla apre la bocca, e si vede il cuore. Colpita affonda, ma la coda batte ancora: scatta via." },
}
local function story(_: number): { Task }
    local done, told = core.storage_get("lanterna"), core.storage_get("secca_detto") == "1"
    local n = math.clamp(tonumber(core.storage_get("lanterna_parte")) or 1, 1, 3)
    local over = done == "guida" or done == "finita"
    local list: { Task } = { { title = "La luce nella nebbia", hint = "Vela è a prua della Morsalto. Parlale: clic destro.", done = told or over } }
    for i, p in PARTS do table.insert(list, { title = p[1], hint = if i == n then "Parla con Vela, a prua, per riprendere." else p[2], done = over or i < n }) end
    table.insert(list, { title = "Un faro che dice la verità", hint = "Sulla vecchia nave dei Morsalto, con Vela.", done = done == "guida" })
    return list
end
M.start("secca", "Le missioni della Secca", function(p)
    for _, t in story(p) do if not t.done then return { t } end end
    return { { title = "La Secca tace", hint = "Il faro guida le navi fuori dalla nebbia. Vela resta perché le va." } }
end, story)
return nil
