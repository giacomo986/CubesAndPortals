--!strict
-- What the other worlds have made of this one, on the server: how many souls
-- are put right and whether they are enough (mods/pact), and how good each part
-- of the Morsalto is (mods/shipyard). Death says the first on the ring, before
-- the fight and while it can still be left; the end is decided by it.
local L = require("./layout")
local P = { souls = 0, need = 0, of = 0, state = "", fate = "", ship = "1 1 1 1 1 1" }
local forced: number? = nil                 -- /battaglia anime N
local KIND = "soglia:la_morte"
local AT = { x = -5.5, z = 56.5 }
local id = 0
local asked: { [number]: number } = {}      -- who has been told, and may go home by asking again
local now, tell = 0.0, 0.0

core.register_mob(KIND, core.register_model(KIND, "morte.gltf"), 20, 2.0, "worker", 0, 1.6, 1, "", 1, 0, true, 0, false, "soglia:never")
core.event.on("pact:count", function(ev)
    P.souls, P.need, P.of, P.state, P.fate = forced or ev.souls, ev.need, ev.of, ev.state, ev.fate
end)
core.event.on("shipyard:levels", function(ev) P.ship = ev.levels end)
function P.forces(n: number?) forced = n end
function P.enough(): boolean return P.souls >= P.need end
-- The last enemy is beaten: what becomes of the two is decided now, and its pieces mend the ship.
function P.won()
    P.fate = if P.enough() then "stay" else "go"
    core.event.emit("pact:sets", { state = "won", fate = P.fate })
    core.event.emit("shipyard:set", { levels = "3 3 3 3 3 3" })
    core.log(`soglia: anime {P.souls} su {P.of}, ne servono {P.need}: {P.fate}`)
end
function P.mine(mob: number): boolean return mob == id and id ~= 0 end
local function count(): string
    local left = P.need - P.souls
    if left <= 0 then return "La Morte: «Il conto torna. È raro. Loro non lo sanno, e tu non dirglielo.»" end
    if left == 1 then return "La Morte: «Ne manca una. Io ho tempo. Loro no.»" end
    return `La Morte: «Ne mancano {left}. Io ho tempo. Loro no.»`
end
core.event.on("core:used_mob", function(ev)
    if ev.target ~= id or id == 0 then return end
    ev.cancel = true
    local p = ev.player :: number
    if asked[p] and now - asked[p] < 9 and core.room() ~= "" then
        asked[p] = nil
        if not core.room_send(p, "") then core.net.send(p, "dice\tLa Morte: «La porta non si apre. Riprova fra un momento.»") end
        return
    end
    asked[p] = now
    core.net.send(p, "dice\t" .. count())
    if core.room() ~= "" then core.notice(p, "Ancora il tasto destro: la Morte ti riporta a casa. Quello che hai fatto qui resta.") end
end)
-- `quiet`: nobody is fighting on the ring.
function P.tick(dt: number, quiet: boolean)
    now += dt
    if quiet and #core.players() > 0 then
        local x, _, z = core.mob_pos(id)
        if id == 0 or x == nil then
            id = core.spawn_mob(KIND, AT.x, L.G + 1.05, AT.z)
            if id ~= 0 then
                core.mob_undying(id, true)
                core.mob_act(id, "clessidra")
            end
        elseif (x - AT.x) ^ 2 + (z - AT.z) ^ 2 > 0.3 then core.mob_place(id, AT.x, L.G + 1.05, AT.z)
        else core.mob_face(id, 0.5, 62.5) end
    elseif id ~= 0 then
        core.mob_remove(id)
        id = 0
    end
    tell -= dt
    if tell > 0 then return end
    tell = 2
    core.net.send(0, "nave\t" .. string.gsub(P.ship, " ", "\t"))
    core.net.send(0, string.format("anime\t%d\t%d\t%d\t%s", P.souls, P.need, P.of, P.fate))
end
return P
