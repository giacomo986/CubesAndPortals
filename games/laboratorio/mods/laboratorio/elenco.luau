--!strict
-- What there is to do in the laboratory, for the bar on the left (missioni.luau).
local M = require("./missioni")
local S = require("./stato")
local D = require("./dado")
local E = { part = 0 }                    -- the fight's, told by init.luau
function E.all(_: number): { M.Task }
    local act = tonumber(S.get("atto")) or 0
    local out: { M.Task } = {
        { title = "Le sette serrature", hint = "Ogni chiave va nella serratura con il suo colore, sulla porta stagna.", have = S.count("chiave"), of = 7, done = S.count("chiave") == 7 },
        { title = "Il robot sul banco", hint = "In officina ogni banco ha un attrezzo e, lì vicino, un pezzo di robot.", have = D.pieces, of = 7, done = D.pieces == 7 },
        { title = "Tre secondi", hint = "Al banco in mezzo all'officina, tieni premuto il tasto destro.", done = S.is("dado") },
        { title = "Il nastro", hint = "Nello studio c'è un registratore ancora acceso.", done = S.is("nastro") },
        { title = "Quello che è rimasto di qua", hint = if E.part == 1 then "Due generatori dietro le reti. Un portale sul bianco là dentro, uno qui: entra e staccali con il destro." else "Nella sala della macchina. Si ferisce solo il nocciolo dorato.", done = S.is("vinto") },
        { title = "Fuori di qui", hint = "Il kart è sulla galleria, a nord. La strada non dura.", done = S.is("fuori") },
    }
    if S.is("fuori") then
        table.insert(out, { title = "Dieci bracci", hint = "Tre prese della macchina sono vuote. Le chiavi arrivano dal cimitero, dalla wasteland e dal faro.", have = S.count_new(), of = 3, done = S.count_new() == 3 })
        if S.count_new() == 3 then
            table.insert(out, { title = "La parola che manca", hint = "Nello studio è tornata la corrente.", done = act >= 2 })
            table.insert(out, { title = "La leva", hint = "Davanti alla breccia. Su, e poi giù. Stavolta lo decidi tu.", done = act >= 3 })
        end
    end
    return out
end
-- On the bar: the first not done.
function E.now(p: number): { M.Task }
    for _, t in E.all(p) do if not t.done then return { t } end end
    return {}
end
return E
