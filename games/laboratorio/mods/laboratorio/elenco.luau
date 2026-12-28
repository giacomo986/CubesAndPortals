--!strict
-- What there is to do in the laboratory, for the bar on the left (missioni.luau).
local M = require("./missioni")
local S = require("./stato")
local D = require("./dado")
local E = {}
E.side = function(_: number): M.Task? return nil end      -- what is on the side (arma.luau), given by init.luau
E.guide = function(_: number): string? return nil end    -- what Dado is saying to do now (guida.luau), given by init.luau
function E.all(p: number): { M.Task }
    local act = tonumber(S.get("atto")) or 0
    local out: { M.Task } = {
        { title = "Le sette serrature", hint = "Ogni chiave va nella serratura con il suo colore, accanto al portone.", have = S.count("chiave"), of = 7, done = S.count("chiave") == 7 },
        { title = "Il robot sul banco", hint = "In officina ogni banco ha un attrezzo e, lì vicino, un pezzo di robot.", have = D.pieces, of = 7, done = D.pieces == 7 },
        { title = "Tre secondi", hint = "Al banco in mezzo all'officina, tieni premuto il tasto destro.", done = S.is("dado") },
        { title = "Il nastro", hint = "Nello studio c'è un registratore ancora acceso.", done = S.is("nastro") },
        { title = "Quello che è rimasto di qua", hint = E.guide(p) or "Nella sala della macchina. Si ferisce solo il nocciolo dorato.", done = S.is("vinto") },
        { title = "Fuori di qui", hint = "Il laboratorio sta per cambiare fase. Il kart è sulla galleria, a nord: la strada non dura.", done = S.is("fuori") },
    }
    if S.is("fuori") then
        table.insert(out, { title = "Dieci bracci", hint = "Tre prese della macchina sono vuote. Le chiavi arrivano dal cimitero, dalla wasteland e dal faro.", have = S.count_new(), of = 3, done = S.count_new() == 3 })
        if S.count_new() == 3 then
            table.insert(out, { title = "La parola che manca", hint = "Nello studio è tornata la corrente.", done = act >= 2 })
            table.insert(out, { title = "La leva", hint = "Davanti alla breccia. Su, e poi giù. Stavolta lo decidi tu.", done = act >= 3 })
            if act >= 3 then table.insert(out, { title = "Di là", hint = "La breccia resta aperta. Tasto destro sulla leva per passare.", done = false }) end
        end
    end
    local more = E.side(p)
    if more then table.insert(out, more) end
    return out
end
-- On the bar: the first not done, and what is on the side while there is no fight.
function E.now(p: number): { M.Task }
    local out: { M.Task } = {}
    for _, t in E.all(p) do
        if not t.done and (#out == 0 or t.side and E.guide(p) == nil) then table.insert(out, t) end
    end
    return out
end
return E
