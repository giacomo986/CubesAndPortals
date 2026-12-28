--!strict
-- The laboratory's battle, on the server (labo_pianta.luau: its ground;
-- labo_schermo.luau: what is seen of it). The cage never stops, and the room
-- turns with it: a quarter at a time, and the wall on one side is the floor.
-- Every side has a brake, to be got at while it is underfoot. With enough of
-- them pulled Dado takes hold of the cage with the machine's arms, its core is
-- bare, and the plate at the room's mouth throws whoever steps on it inside:
-- from out here the cage's discharges stop every shot. Four hits and it shakes
-- itself free. Three times, each its own way:
--
--   1  two brakes, and nobody about;
--   2  three, with the Scarti coming at every turn;
--   3  all four, the room turning either way; and Dado, holding on, is what they
--      and the echo go for: taken apart, he is put together by staying near him.
--
-- What is done to the seams, or to the echo, hurries the next turn.
--
-- And while the cage is held, Dado himself can be taken up (right button) and thrown in: a die. He goes from the core to a wall;
-- turn the room while he is on it (either button) and that wall is the ceiling, and down he comes, bigger every time.
-- Five walls, and he stops on a face. He is loaded.
local L = require("./layout")
local M = require("./mondi")
local P = require("./labo_pianta")
local Q = {}
local I, G = P.I, L.G
local X = M.LIST[I].x
Q.I = I
Q.PER = 4                                   -- hits on the core each time it is held
Q.title = "scariche"
Q.late = 0.0
local EVERY = 24.0                          -- seconds from one turn to the next
local HOLD = { 3.0, 6.0, 9.0 }              -- seconds Dado takes to get hold of it, by round
local MEND = 3.0                            -- seconds near him to put him together
local WHOLE = 4                             -- blows he takes

core.register_mob("soglia:dado", core.register_model("soglia:dado", "dado.gltf"), 1000, 5.2, "worker", 0, 1, 1, "", 1, nil, false, nil, false, "soglia:never")
core.register_model("soglia:dado_tiro", "dado_tiro.gltf")
core.register_mob("soglia:scarto", core.register_model("soglia:scarto", "scarto.gltf"), 20, 5.0, "worker", 0, 1, 1, "", 1, nil, false, nil, false, "soglia:never")

type Battle = {
    there: (i: number) -> { number }, tells: (i: number, text: string) -> (), sound: (i: number, name: string) -> (),
    hurts: (p: number, n: number) -> (), bares: (i: number) -> (), bare: (i: number) -> boolean, holds: (i: number, secs: number) -> (), core: (i: number, n: number) -> (), points: (i: number) -> number, count: () -> number, open: (i: number) -> boolean,
    waits: (i: number, secs: number) -> (), alone: (i: number, secs: number) -> (), moves: (i: number, to: (x: number, y: number, z: number) -> (number, number, number)) -> (),
}
type Scarto = { id: number, does: string, t: number, tx: number, tz: number, struck: boolean, x: number, y: number, z: number }
local B: Battle
local T = 0.0
local phase, since = "", 0.0                -- "", "freni", "blocca", "aperto", "fine"
local q = 0                                 -- quarters the room has turned
local turning: { at: number, dir: number }? = nil
local next_turn, calm = 0.0, 0.0            -- calm: till when the floor of the lamps does not bite
local pulled: { boolean } = {}
local cracks, hold, empty, was = 0.0, 0.0, 0.0, 1
local dado, dado_hp, dado_down, dado_safe, mended = 0, WHOLE, false, 0.0, 0.0
local clip = ""
local giddy = 0.0
local scarti: { Scarto } = {}
local shelf = false
local flying: { [number]: { t: number, high: boolean } } = {}
local said: { { t: number, text: string } } = {}
local spoken = 0.0
local after: { { t: number, run: () -> () } } = {}

-- Dado as a die. does: "" | "mano" | "volo" | "parete" | "gira" | "scivola" | "salta" | "fermo" | "torna"; till when; on how many
-- walls he has been, how many times well; on which wall (-1 left, 1 right); how many turns the act after this one is spared.
local die = { does = "", at = 0.0, till = 0.0, n = 0, good = 0, side = -1, early = 0.0, blows = 0 }
local prize = false
function Q.mine(id: number): boolean
    local kind = core.mob_kind(id)
    return kind == "soglia:dado" or kind == "soglia:scarto"
end
local function round(): number return math.clamp(B.points(I) // Q.PER + 1, 1, 3) end
function Q.need(): number return 20 + 2 * (if B then B.count() else 0) end
function Q.cracked(): number return cracks end
local function sends()
    local mask = ""
    for s = 1, 4 do mask ..= if pulled[s] then "1" else "0" end
    B.tells(I, string.format("labo\t%s\t%d\t%d\t%s\t%.2f\t%.2f\t%d\t%.2f\t%.2f", phase, round(), q, mask, next_turn, hold / HOLD[round()], dado, if dado_down then mended / MEND else -1, since))
end
local function goes(to: string)
    phase, since = to, T
    sends()
end
local function says(wait: number, text: string)
    spoken = math.max(T, spoken) + wait
    table.insert(said, { t = spoken, text = text })
    spoken += 2.6
end
local function hush() said, spoken = {}, 0 end
local function later(secs: number, run: () -> ()) table.insert(after, { t = T + secs, run = run }) end
local function sound(name: string, x: number, y: number, z: number) core.play_sound("soglia:" .. name, X + x, G + y, z) end
local ids: { [string]: number } = {}
local function node(name: string): number
    local id = ids[name]
    if id == nil then
        id = core.node_id("soglia:" .. name)
        ids[name] = id
    end
    return id
end
-- The room as it stands turned `to`, block by block where it is not so already.
local function paints(to: number)
    local all: { [string]: string } = {}
    local at: { [string]: { number } } = {}
    local function key(x: number, y: number, z: number): string return `{x} {y} {z}` end
    -- What stood there goes first: air, or the shell under a stripe.
    for from = 0, 3 do
        P.stands(from, function(x, y, z, _)
            local k = key(x, y, z)
            if at[k] then return end
            at[k] = { x, y, z }
            all[k] = if math.max(math.abs(x), math.abs(y - P.MID)) > P.HALF then "pavimento" else ""
        end)
    end
    P.stands(to, function(x, y, z, name) all[key(x, y, z)] = name end)
    for k, name in all do
        local c = at[k]
        local id = if name == "" then 0 else node(name)
        if core.get_block(X + c[1], G + c[2], c[3]) ~= id then core.set_block(X + c[1], G + c[2], c[3], id) end
    end
end
-- The ledge in the cage, there while it is held.
local function ledge(on: boolean)
    if shelf == on then return end
    shelf = on
    local s = P.SHELF
    for x = s[1], s[2] do for z = s[4], s[5] do
        local edge = x == s[1] or x == s[2] or z == s[4] or z == s[5]
        core.set_block(X + x, G + s[3], z, if not on then 0 elseif edge then node("riga") else node("pannello"))
    end end
end

local function acts(name: string)
    if dado ~= 0 and clip ~= name then
        clip = name
        core.mob_act(dado, name)
    end
end
local function clears()
    if dado ~= 0 then core.mob_remove(dado) end
    for _, s in scarti do core.mob_remove(s.id) end
    dado, scarti, after, clip = 0, {}, {}, ""
    dado_hp, dado_down, mended = WHOLE, false, 0
    die.does, prize = "", false
    hush()
end
local function comes(): boolean
    dado = core.spawn_mob("soglia:dado", X + P.DADO[1], G + 1, P.DADO[2])
    if dado == 0 then return false end
    core.mob_undying(dado, true)
    return true
end
local FALLS = { "Testa qui. Il resto là. Venite voi, io non posso.", "Smontato. Tre secondi vicino a me, per favore.", "Di nuovo. Le viti sono quelle grigie." }
local HIT = { "Ahi. Annotato.", "Quel pannello era originale.", "Sto lavorando." }
-- A blow on him. Taken apart he lets go.
local function knocks(n: number)
    if dado == 0 or dado_down or T < dado_safe or die.does ~= "" then return end
    dado_safe = T + 1.5
    dado_hp -= n
    sound("dado_colpo", P.DADO[1], 2, P.DADO[2])
    if dado_hp > 0 then
        hush()
        says(0, HIT[math.random(#HIT)])
        return
    end
    dado_down, mended = true, 0
    acts("death")
    sound("dado_ferma", P.DADO[1], 2, P.DADO[2])
    hush()
    says(0, FALLS[math.random(#FALLS)])
    sends()
end

local function begins(first: boolean)
    cracks, hold, pulled = 0, 0, {}
    Q.late = 0
    -- On his way back he pulled one himself.
    if prize then pulled[P.WANTS[round()][1]] = true end
    prize = false
    goes("freni")
    next_turn = T + EVERY - 4
    if not first then return end
    local r = round()
    if r == 1 then
        says(0.6, "La gabbia gira, e la stanza con lei. Io ho i piedi magnetici. Voi no.")
        says(0, "Un freno per lato. Tirate quello che avete sotto, poi il lato gira.")
    elseif r == 2 then
        says(0.4, "Ha capito il trucco: adesso servono tre freni.")
        says(0, "E stanno arrivando gli Scarti. Non sono miei. Non più.")
    else
        says(0.4, "Tutti e quattro, stavolta. E gira da tutte e due le parti.")
        says(0, "Quando la tengo, tenete lontano il resto da me.")
    end
end

-- ------------------------------------------------ the turn
local function turns()
    if turning or phase ~= "freni" then return end
    -- In the third round either way, but not away from a brake still to be pulled.
    local dir = 1
    if round() == 3 then
        local right, left = false, false
        for _, s in P.WANTS[3] do
            if not pulled[s] then
                right, left = right or P.slot(s, q) == 1, left or P.slot(s, q) == 3
            end
        end
        if left and (not right or math.random() < 0.5) then dir = -1 end
    end
    turning = { at = T + P.WARN, dir = dir }
    cracks = 0
    B.waits(I, P.WARN + P.TURN + 3)
    B.tells(I, string.format("labo_giro\t%.2f\t%d", T + P.WARN, dir))
    B.tells(I, if dir > 0 then "colpo\tLa stanza gira: la parete destra sarà il pavimento" else "colpo\tLa stanza gira: la parete sinistra sarà il pavimento")
    B.sound(I, "allarme")
end
local function free(x: number, y: number, z: number): boolean
    for _, up in { 0.1, 1.7 } do
        for _, a in { -0.3, 0.3 } do
            for _, b in { -0.3, 0.3 } do
                if core.get_block(math.floor(x + a), math.floor(y + up), math.floor(z + b)) ~= 0 then return false end
            end
        end
    end
    return true
end
local function waves()
    local r = round()
    if r < 2 then return end
    local n = math.min(4, r + #B.there(I) - 1) - #scarti
    for k = 1, n do
        local x, z = (if k % 2 == 0 then 1 else -1) * (10 + math.random() * 4), -6 + math.random() * 22
        later(1.6 + k * 0.5, function()
            local id = core.spawn_mob("soglia:scarto", X + x, G + 1.05, z)
            if id == 0 then return end
            table.insert(scarti, { id = id, does = "posa", t = 0.8, tx = 0, tz = 0, struck = false, x = X + x, y = G + 1, z = z })
            B.tells(I, string.format("labo_varco\t%.1f\t%.1f\t%.1f", X + x, G + 1.6, z))
            sound("scarto", x, 1, z)
        end)
    end
end
-- The quarter is done: the sides are where they were seen to go, and everybody with them.
local function falls(dir: number)
    turning = nil
    q = (q + dir) % 4
    core.storage_set("labo", tostring(q))
    paints(q)
    calm = T + 5
    next_turn = T + EVERY - (if round() == 3 then 5 else 0)
    for _, p in B.there(I) do
        local x, y, z = core.player_pos(p)
        local lx, ly, lz = core.player_look(p)
        if x == nil or z < -30 then continue end
        local dx, dy = P.turned(x - X - 0.5, y + 1.62 - G - 17.5, dir)
        local nx = X + 0.5 + math.clamp(dx, -15.6, 15.6)
        local ny = G + math.clamp(dy + 17.5 - 1.62, 1.05, 31.5)
        for _ = 1, 24 do
            if free(nx, ny, z) then break end
            if ny < G + 9 then ny += 0.5 else nx += if nx > X then -0.5 else 0.5 end
        end
        core.no_fall(p, 5)
        core.player_place(p, nx, ny, z, lx or 0, ly, lz)
    end
    -- The echo comes down along the side of the room, and strikes nobody meanwhile.
    B.moves(I, function(x, _, z)
        return X + 0.5 + (if x > X then 12 else -12), G + 6, math.clamp(z, -16, 18)
    end)
    for _, s in scarti do core.mob_place(s.id, X + (if s.x > X then 12 else -12), G + 4, math.clamp(s.z, -14, 18)) end
    if dado ~= 0 then core.mob_place(dado, X + P.DADO[1], G + 1, P.DADO[2]) end
    B.tells(I, `labo_girata\t{q}`)
    B.sound(I, "crollo")
    waves()
    sends()
end

-- ------------------------------------------------ the die
local function dies(does: string, secs: number)
    die.does, die.at, die.till = does, T, T + secs
    B.tells(I, string.format("labo_dado\t%s\t%.2f\t%d\t%d\t%d", does, T, die.n, die.good, die.side))
end
local CX, CY, CZ = P.CORE_AT[1], P.CORE_AT[2], P.CORE_AT[3]
local function strikes(n: number)
    sound("lamiera_urto", CX, CY, CZ + 8)
    B.sound(I, "dado_colpo")
    if n > 0 and phase == "aperto" then B.core(I, n) end
end
-- The room goes over once, quick, and nobody with it: what was on the left or on the right is over their heads.
local function whirls()
    local dir = -die.side
    q = (q + dir) % 4
    core.storage_set("labo", tostring(q))
    paints(q)
    for _, p in B.there(I) do
        local x, y, z = core.player_pos(p)
        if x and z > -30 and not free(x, y, z) then
            core.no_fall(p, 3)
            core.player_place(p, X + 0.5, G + 1.1, -21, 0, 0.2, -1)
        end
    end
    for _, s in scarti do core.mob_place(s.id, X + (if s.x > X then 12 else -12), G + 3, math.clamp(s.z, -14, 18)) end
    B.tells(I, `labo_girata\t{q}\t1`)
end
local function comes_home()
    dies("torna", P.HOME)
    later(P.HOME, function()
        if dado == 0 then return end
        die.does = ""
        core.mob_place(dado, X + P.DADO[1], G + 1, P.DADO[2])
        core.mob_face(dado, X, P.DADO[2] + 12)
        acts("dad_apre")
        sound("dado_torna", P.DADO[1], 2, P.DADO[2])
        giddy = T + 2.2
    end)
end
local function taken()
    if phase ~= "aperto" or die.does ~= "" or dado == 0 or dado_down or T < giddy or not B.bare(I) then return end
    die.n, die.good, die.side, die.early, die.blows = 0, 0, -1, 0, 0
    B.holds(I, 34)
    B.waits(I, 40)
    B.alone(I, 30)
    hush()
    says(0, "Attenzione alle viti.")
    acts("dad_piega")
    -- The ledge is in the way of seeing it, if nobody is on it.
    local inside = false
    for _, p in B.there(I) do
        local _, _, z = core.player_pos(p)
        if flying[p] or (z and z < -30) then inside = true end
    end
    if not inside then ledge(false) end
    dies("mano", P.FOLDS)
end
local function wall()
    die.n += 1
    die.side = -die.side
    dies("parete", P.STAYS)
    sound("dado_colpo", CX + die.side * 14, CY, CZ)
    if die.n == 1 then
        hush()
        says(0, "Sulla parete! Adesso girate la stanza!")
    end
end
-- He has come down on it.
local function lands()
    strikes(if die.n % 2 == 0 then 1 else 0)
    if die.does == "" or die.does == "torna" then return end
    if die.n < P.WALLS then
        dies("salta", P.HOPS)
        if die.n == 3 and die.good >= 2 then
            hush()
            says(0, "Sto crescendo. È imbarazzante.")
        end
        return
    end
    Q.late = 5.5
    dies("fermo", 99)
    hush()
    spoken = T + P.ONE - 0.1
    says(0, "Uno.")
    spoken = T + P.SIX - 0.1
    says(0, "...No. Sei.")
end
local function rolls()
    if die.does == "" then return end
    -- He is not to be seen meanwhile.
    if die.does ~= "mano" and die.does ~= "torna" and dado ~= 0 then core.mob_place(dado, X + P.DADO[1], G + 50, P.DADO[2]) end
    if die.does == "fermo" then
        local all = if die.good >= 3 then 2 else 1
        while die.blows < all and T >= die.at + P.BLOWS[die.blows + 1] do
            die.blows += 1
            prize = true
            local last = die.blows == all
            B.sound(I, if last then "cannonata" else "botto")
            strikes(1)
            if last and die.does == "fermo" then
                -- Not enough, this time: the core is still there, for a while.
                prize = false
                comes_home()
                B.holds(I, 11)
                ledge(true)
                hush()
                says(1.4, "Sei, ma piccolo. Finite voi: la piastra è là.")
            end
            if die.does ~= "fermo" then break end
        end
        return
    end
    if T < die.till then return end
    if die.does == "mano" then
        dies("volo", P.FLIES)
        sound("lancio", P.DADO[1], 2, P.DADO[2])
    elseif die.does == "volo" then
        strikes(0)
        dies("salta", P.HOPS)
    elseif die.does == "salta" then wall()
    elseif die.does == "parete" then dies("scivola", P.DROPS)       -- nobody turned it
    elseif die.does == "gira" then lands()
    elseif die.does == "scivola" then lands() end
end
core.event.on("core:used_mob", function(ev)
    if dado == 0 or ev.target ~= dado then return end
    ev.cancel = true
    taken()
end)
core.event.on("core:net_message", function(ev)
    if ev.text ~= "labo_gira" or die.does == "" or phase ~= "aperto" or not table.find(B.there(I), ev.player :: number) then return end
    if die.does ~= "parete" then
        if die.does == "salta" then die.early = T + 0.5 end     -- too soon
        return
    end
    if T < die.early then return end
    die.good += 1
    dies("gira", P.ROLLS + P.DROPS)
    B.sound(I, "macchina")
    later(P.ROLLS, function() if die.does == "gira" then whirls() end end)
end)

-- ------------------------------------------------ its core
function Q.cracks(n: number)
    if phase ~= "freni" or turning then return end
    cracks += n
    if cracks >= Q.need() then turns() end
end
-- Whether a shot from there gets to the core.
function Q.reaches(_x: number, _y: number, z: number): boolean return z < P.IN_CAGE and die.does == "" end
local function grips()
    for _, s in P.WANTS[round()] do if not pulled[s] then return end end
    hold = 0
    goes("blocca")
    hush()
    says(0, if round() == 3 then "Quattro freni dentro. La prendo. Teneteli lontani!" else "Freni dentro. Adesso la tengo io.")
    B.sound(I, "macchina")
end
function Q.opened()
    turning = nil
    ledge(true)
    goes("aperto")
    hush()
    says(0.3, if round() == 1 then "Presa! Sulla piastra: vi lancio dentro. Da fuori non passa niente." else "Ferma. Sulla piastra, svelti!")
    says(0, "Oppure lanciate me. Sono un dado, è il mio mestiere.")
end
local function back(p: number)
    flying[p] = nil
    core.body_movement(p)
end
-- Out of the cage, whoever is in it.
local function empties()
    for _, p in B.there(I) do
        local x, _, z = core.player_pos(p)
        if x and z < -28.5 then
            core.no_fall(p, 4)
            core.player_place(p, math.clamp(x, X - 6, X + 6), G + 4, -21, 0, 0.1, -1)
            core.player_launch(p, 0, 4, 9, 1)
        end
        if flying[p] then back(p) end
    end
    ledge(false)
end
function Q.hidden()
    empties()
    local r = round()
    if die.does ~= "" and die.does ~= "torna" then
        comes_home()
        says(P.HOME + 0.3, "Truccato? Calibrato.")
        if prize then says(0, "E tornando ho tirato un freno. Prego.") end
    elseif r == was then says(0, "Si è liberata. Riproviamo: i freni si tirano di nuovo.") end
    begins(r ~= was)
    was = r
    next_turn = T + 6
end
function Q.closed()
    empties()
    goes("fine")
    after = {}
    hush()
    for _, s in scarti do core.mob_remove(s.id) end
    scarti = {}
    local long = 0.0
    if die.does ~= "" then
        comes_home()
        says(P.HOME + 0.3, "Truccato? Calibrato.")
        long = 3.6
    end
    later(long, function() acts("saluta") end)
    later(long + 4.5, clears)
end
function Q.resets()
    if B == nil then return end
    clears()
    ledge(false)
    turning, phase, was, empty = nil, "", 1, 0
end
-- While he takes hold of the cage the echo goes for Dado.
function Q.lure(): (number?, number?)
    if phase == "blocca" and round() > 1 and not dado_down then return X + P.DADO[1], P.DADO[2] + 3 end
    return nil, nil
end
function Q.caught() knocks(WHOLE) end
-- The first Scarto along a line, and how far.
function Q.along(x: number, y: number, z: number, dx: number, dy: number, dz: number, far: number): (number?, number)
    local best, at = nil, far
    for _, s in scarti do
        local d = (s.x - x) * dx + (s.y + 0.6 - y) * dy + (s.z - z) * dz
        if d > 0 and d < at and (x + dx * d - s.x) ^ 2 + (y + dy * d - s.y - 0.6) ^ 2 + (z + dz * d - s.z) ^ 2 < 0.8 then best, at = s.id, d end
    end
    return best, at
end
-- Its blow here: a discharge from the ceiling on each, and one beside.
function Q.blow(list: { number }, hard: number, mark: (kind: string, delay: number, x: number, z: number, r: number, hurt: number, high: number) -> ())
    for _, p in list do
        local x, y, z = core.player_pos(p)
        if x == nil then continue end
        for n = 0, 1 + hard // 3 do
            local a = math.random() * math.pi * 2
            local px, pz = x + math.cos(a) * n * 5, z + math.sin(a) * n * 5
            local _, _, _, d = core.raycast(px, y + 1.2, pz, 0, -1, 0, 12)
            mark("scarica", 1.4 + n * 0.35, px, pz, 3.0, 4, math.max(0, if d then y + 1.2 - d - G - 1 else 0))
        end
    end
end

-- ------------------------------------------------ the Scarti
local function leaps(list: { number }, dt: number)
    local busy = 0
    for _, s in scarti do if s.does == "punta" or s.does == "salto" then busy += 1 end end
    for k = #scarti, 1, -1 do
        local s = scarti[k]
        local x, y, z = core.mob_pos(s.id)
        if x == nil or y < G - 4 then
            if x then core.mob_remove(s.id) end
            table.remove(scarti, k)
            B.tells(I, string.format("labo_schizzo\t%.1f\t%.1f\t%.1f", s.x, s.y + 0.5, s.z))
            sound("scarto_giu", s.x - X, 1, s.z)
            continue
        end
        s.x, s.y, s.z = x, y, z
        s.t -= dt
        if s.does == "salto" and not s.struck then
            for _, p in list do
                local px, py, pz = core.player_pos(p)
                if px and (px - x) ^ 2 + (pz - z) ^ 2 < 2 and math.abs(py + 0.6 - y) < 1.6 then
                    s.struck = true
                    B.hurts(p, 3)
                    break
                end
            end
            if not s.struck and not dado_down and (X + P.DADO[1] - x) ^ 2 + (P.DADO[2] - z) ^ 2 < 2.5 then
                s.struck = true
                knocks(1)
            end
        end
        if s.t > 0 then continue end
        if s.does == "punta" then
            s.does, s.t = "salto", 0.55
            core.mob_act(s.id, "salto")
            core.mob_velocity(s.id, (s.tx - x) / 0.5, 5.6, (s.tz - z) / 0.5)
            sound("scarto", x - X, 1, z)
            continue
        elseif s.does == "salto" then
            s.does, s.t = "posa", 1.2
            core.mob_act(s.id, "")
            continue
        end
        s.does, s.t = "posa", 0.35
        local bx, by, bz, best = nil :: number?, 0.0, 0.0, 1e9
        for _, p in list do
            local px, py, pz = core.player_pos(p)
            if px and (px - x) ^ 2 + (pz - z) ^ 2 < best then bx, by, bz, best = px, py, pz, (px - x) ^ 2 + (pz - z) ^ 2 end
        end
        -- While he holds the cage it is him they want.
        if phase == "blocca" and not dado_down and s.id % 3 ~= 0 then bx, by, bz = X + P.DADO[1], G + 1, P.DADO[2] end
        if bx == nil then continue end
        local far = math.max(0.1, math.sqrt((bx - x) ^ 2 + (bz - z) ^ 2))
        if far < 5.5 and math.abs(by - y) < 2 and busy < 2 then
            busy += 1
            local f = math.min(5.5, far + 1) / far
            s.does, s.t, s.struck, s.tx, s.tz = "punta", 0.7, false, x + (bx - x) * f, z + (bz - z) * f
            core.mob_goto(s.id, math.floor(x), math.floor(y + 0.1), math.floor(z))
            core.mob_face(s.id, bx, bz)
            core.mob_act(s.id, "punta")
            B.tells(I, string.format("labo_riga\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f", x, y + 0.08, z, s.tx, s.tz))
        else
            local a = s.id * 2.4
            core.mob_goto(s.id, math.floor(bx + math.cos(a) * 2.6), G + 1, math.floor(bz + math.sin(a) * 2.6))
        end
    end
end

-- ------------------------------------------------ every tick
local function pulls(list: { number })
    for _, s in P.WANTS[round()] do
        if pulled[s] or P.slot(s, q) ~= 0 then continue end
        local bx, by, bz = P.brake(s, q, 0)
        for _, p in list do
            local x, y, z = core.player_pos(p)
            if x and (x - X - bx) ^ 2 + (z - bz) ^ 2 < 3.2 and math.abs(y - G - by) < 1.3 then
                pulled[s] = true
                sound("leva", bx, by, bz)
                B.tells(I, `labo_leva\t{s}`)
                local n, all = 0, #P.WANTS[round()]
                for _, w in P.WANTS[round()] do if pulled[w] then n += 1 end end
                if n < all then
                    hush()
                    says(0, if all - n == 1 then "Bene. Ne manca uno." elseif all - n == 2 then "Bene. Ne mancano due." else "Bene. Ne mancano tre.")
                    -- What is left is not down here.
                    next_turn = math.min(next_turn, T + 5)
                end
                sends()
                break
            end
        end
    end
    if not turning then grips() end
end
local function bites(list: { number })
    if phase ~= "freni" or T < calm or turning or P.slot(P.LIVE, q) ~= 0 then return end
    for _, p in list do
        local x, y, z = core.player_pos(p)
        if x and y < G + 1.4 and z > P.LIVE_Z[1] and z < P.LIVE_Z[2] and math.abs(x - X - 0.5) < 15 then
            core.player_launch(p, 0, 6, 0, 0.6)
            B.hurts(p, 2)
        end
    end
end
local function throws(list: { number })
    for _, p in list do
        local x, y, z = core.player_pos(p)
        if x == nil then continue end
        local f = flying[p]
        if f then
            local landed = z < -36 and y > G + 13.9 and T > f.t + 1.6
            if landed or T > f.t + 4.5 or (z > -30 and T > f.t + 1.5) then back(p) end
        elseif phase == "aperto" and y < G + 2.2 and (x - X - P.PAD[1]) ^ 2 + (z - P.PAD[2]) ^ 2 < 3.6 then
            flying[p] = { t = T, high = false }
            core.no_fall(p, 6)
            core.body_movement(p, 5, 7, 0, 8, -8, 24)
            core.player_launch(p, 0, 15.4, -5.6, 3)
            sound("lancio", 0, 2, z)
        end
        -- Short of the ledge, or off it: from the plate again.
        if z < -29.2 and y < G - 1 then
            if f then back(p) end
            core.no_fall(p, 3)
            core.player_place(p, X + 0.5, G + 1.1, -21, 0, 0.2, -1)
        end
    end
end
local function mends(list: { number }, dt: number)
    if not dado_down then return end
    local hands = 0
    for _, p in list do
        local x, y, z = core.player_pos(p)
        if x and (x - X - P.DADO[1]) ^ 2 + (z - P.DADO[2]) ^ 2 < 11 and y < G + 3 then hands += 1 end
    end
    if hands == 0 then return end
    local old = mended
    mended += dt * hands
    if old // 0.5 ~= mended // 0.5 then sound("ripara", P.DADO[1], 1.5, P.DADO[2]) end
    if mended < MEND then return end
    dado_down, dado_hp, dado_safe, mended = false, WHOLE, T + 8, 0
    acts("")
    sound("dado_torna", P.DADO[1], 2, P.DADO[2])
    hush()
    says(0, "Rimontato. Il braccio sinistro è storto, ma tiene.")
    sends()
end

local sweep = 0.0
local function talks()
    local s = said[1]
    if s and T >= s.t then
        table.remove(said, 1)
        sound("dado_parla", P.DADO[1], 2, P.DADO[2])
        B.tells(I, `dice\tDado: «{s.text}»`)
    end
end
function Q.tick(t: number, dt: number, battle: Battle)
    T, B = t, battle
    for k = #after, 1, -1 do
        local a = after[k]
        if a and T >= a.t then
            table.remove(after, k)
            a.run()
        end
    end
    local list = B.there(I)
    if phase == "fine" then
        -- Whoever is on their way into the cage as it goes.
        for p in flying do back(p) end
        talks()
        return
    end
    if #list == 0 or not B.open(I) then
        empty += dt
        for p in flying do back(p) end
        if empty > 5 and phase ~= "" then
            clears()
            ledge(false)
            turning, phase = nil, ""
        end
        return
    end
    empty = 0
    if dado == 0 or core.mob_pos(dado) == nil then
        clears()
        if not comes() then return end
        q = (tonumber(core.storage_get("labo") or "0") or 0) % 4
        paints(q)
        was = round()
        if phase ~= "aperto" then begins(true) end
    end
    talks()
    rolls()
    if turning and T >= turning.at + P.TURN then falls(turning.dir) end
    if phase == "freni" then
        if not turning and T > next_turn then turns() end
        pulls(list)
    elseif phase == "blocca" then
        if not dado_down then hold += dt end
        if hold >= HOLD[round()] then B.bares(I) end
    end
    if not dado_down and die.does == "" and T > giddy then acts(if turning then "paura" elseif phase == "blocca" or phase == "aperto" then "regge" elseif #said > 0 or T < spoken then "talk" else "") end
    bites(list)
    throws(list)
    mends(list, dt)
    leaps(list, dt)
    sweep -= dt
    if sweep > 0 then return end
    sweep = 0.5
    -- Whoever stays up on a wall's things gets down when they like.
    for _, p in list do core.no_fall(p, 3) end
    sends()
    if die.does ~= "" or T < giddy then return end
    if clip == "" or clip == "talk" then
        local x, _, z = core.player_pos(list[1])
        if x then core.mob_face(dado, x, z) end
    elseif not dado_down then core.mob_face(dado, X, -50) end
end
return Q
