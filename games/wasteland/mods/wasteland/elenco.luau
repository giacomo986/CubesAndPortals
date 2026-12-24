--!strict
-- What there is to do in the wasteland, for the bar on the screen
-- (missioni.luau): read from what the others keep.
local M = require("./missioni")
type Task = M.Task
local function is(key: string): boolean return core.storage_get(key) == "1" end
local function story(p: number): { Task }
    local n = 0
    for i = 1, 4 do if is("invitato:" .. i) then n += 1 end end
    return {
        { title = "La lista degli invitati", hint = "È nell'autobus mezzo sepolto, a sinistra della strada.", done = is("lista") or n == 4 },
        { title = "Quattro invitati", hint = "Ascoltali nei rottami lungo la strada e chiamali per nome.", have = n, of = 4, done = n == 4 },
        { title = "L'anello per Lisandra", hint = "Riportalo a lei, nella corte dietro l'altare del cimitero.", done = n == 4 and core.bag_count(p, "wasteland:fede") == 0 },
    }
end
M.start("wasteland", "Le missioni della wasteland", function(p)
    for _, t in story(p) do if not t.done then return { t } end end
    return { { title = "La lista è completa", hint = "Per ora la strada è in pace. Dello sposo si sente solo parlare." } }
end, story)
return nil
