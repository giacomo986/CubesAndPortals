--!strict
-- The crypt's battle, on the server (cripta_pianta.luau: its ground;
-- cripta_schermo.luau: what is seen of it). The shell is shut on every side,
-- and no blow opens it: Pepe's bombs do. Black powder comes off its seams in
-- lumps as they are struck, or its echo; three lumps in Pepe's cauldron are a
-- bomb, and the bomb bares the core for four hits. Three times, each its own way:
--
--   1  in the ruins: Pepe throws it from here;
--   2  the lava rises, and one climbs on the tombs; the bomb goes through Bruno's
--      way, which has to warm up first: keep the echo off him;
--   3  the powder falls on what hangs over the crypt, through a portal. Nothing
--      goes in from outside any more: Bruno takes the bomb in, and lights it.
--
-- And with the core bare there is the big one: three more lumps, on the ground this time, and Pepe makes a bomb as tall as a
-- house. Bruno drops it through a door that comes out over itself, so that it falls and falls, while the two argue about who
-- is to light it; it lights itself; and the last door is in the core. A whole act of it.
local F = require("./faces")
local L = require("./layout")
local M = require("./mondi")
local P = require("./cripta_pianta")
local K = {}
local I, G = P.I, L.G
local X = M.LIST[I].x
K.I = I
K.late = 0.0
K.PER = 4                                   -- hits on the core for each bomb
local LUMPS, HOLDS = 3, 3
local HEAT = 9.0                            -- seconds Bruno's way takes

for _, who in { "pepe", "bruno" } do
    core.register_mob("soglia:" .. who, core.register_model("soglia:" .. who, who .. ".gltf"), 1000, 2.6, "worker", 0, 1, 1, "", 1, nil, false, nil, false, "soglia:never")
    F.setup(who)
end
core.register_item("soglia:bomba", 1)
core.register_model("soglia:bomba_held", "bomb_held.gltf")
core.register_item("soglia:mazzuolo", 1)
core.register_model("soglia:mazzuolo_held", "mazzuolo_held.gltf")
local SOOT = core.register_model("soglia:pepe_soot", "pepe_soot_1.gltf")

type Battle = {
    there: (i: number) -> { number }, tells: (i: number, text: string) -> (), sound: (i: number, name: string) -> (),
    hurts: (p: number, n: number) -> (), bares: (i: number) -> (), points: (i: number) -> number, count: () -> number, open: (i: number) -> boolean,
    core: (i: number, n: number) -> (), bare: (i: number) -> boolean, holds: (i: number, secs: number) -> (), waits: (i: number, secs: number) -> (), alone: (i: number, secs: number) -> (),
}
type Lump = { n: number, x: number, y: number, z: number, t: number, by: number }
type Actor = { id: number, face: F.Face, up: number }
local B: Battle
local T = 0.0
local actors: { [string]: Actor } = {}
local function body(who: string): number
    local a = actors[who]
    return if a then a.id else 0
end
local phase = ""                            -- "", "polvere", "scalda", "va" (the bomb on its way), "aperto", "fine"
local since, heat, got, fallen, cracks, empty = 0.0, 0.0, 0, 0, 0.0, 0.0
local lumps: { Lump } = {}
-- A lump, to everybody there: in whose hands (-1 one's own, else that player's body, 0 nobody's).
local function shows(l: Lump)
    for _, p in B.there(I) do
        core.net.send(p, string.format("crip_polvere\t%d\t%.1f\t%.1f\t%.1f\t%.2f\t%d", l.n, X + l.x, G + l.y, l.z, l.t, if l.by == 0 then 0 elseif l.by == p then -1 else core.player_body(l.by)))
    end
end
-- The bomb's number: mods/miccia's, which counts every meeting with them; without it, this one's own.
local number = "64"
core.event.on("core:world_ready", function()
    pcall(function() core.event.on("miccia:number", function(ev) if ev.place == "soglia" then number = ev.pepe end end) end)
end)
local names, tide_at, next_tide = 0, -99.0, 0.0
local gate = false                          -- the portal up, open
local said: { { t: number, who: string, look: string, text: string, voice: string? } } = {}
local after: { { t: number, run: () -> () } } = {}

-- The big bomb: "" | "monta" | "cade" | "botto"; since when, with how much powder in it, and till when the core waits for it.
local big = { stage = "", t = 0.0, n = 0, from = 0.0, held = 0.0, fell = 0 }
local prize = false                         -- the next bomb has its first lump already
function K.mine(id: number): boolean
    local kind = core.mob_kind(id)
    return kind == "soglia:pepe" or kind == "soglia:bruno"
end
local function round(): number return math.clamp(B.points(I) // K.PER + 1, 1, 3) end
function K.need(): number return 22 + 3 * (if B then B.count() else 0) end
function K.cracked(): number return cracks end
local function sends()
    B.tells(I, string.format("crip\t%s\t%d\t%d\t%.2f\t%.2f\t%.2f\t%d\t%d", phase, round(), got, heat / HEAT, since, tide_at,
        body("pepe"), body("bruno")))
end
local function goes(to: string)
    phase, since = to, T
    sends()
end
local VOICE = { ["Ti farai male, Pepe."] = "bruno_line01", ["Quasi. Di nuovo."] = "bruno_line02", ["Un attimo. Si deve scaldare."] = "bruno_line12",
    ["Questa volta no!"] = "pepe_line01", ["...Quasi."] = "pepe_line02" } :: { [string]: string }
-- Said one after the other, `wait` from now or from the last of them.
local spoken = 0.0                          -- when the last of them will have been said
local function says(wait: number, who: string, look: string, text: string)
    spoken = math.max(T, spoken) + wait
    table.insert(said, { t = spoken, who = who, look = look, text = text, voice = VOICE[text] })
    spoken += 2.8
end
local function hush() said, spoken = {}, 0 end
local function later(secs: number, run: () -> ()) table.insert(after, { t = T + secs, run = run }) end
local function sound(name: string, x: number, y: number, z: number) core.play_sound("soglia:" .. name, X + x, G + y, z) end
local function rift(n: number, open: boolean, x: number, y: number, z: number)
    B.tells(I, string.format("crip_varco\t%d\t%d\t%.1f\t%.1f\t%.1f", n, if open then 1 else 0, X + x, G + y, z))
    if open then sound("portale", x, y, z) end
end
local function clears()
    for _, a in actors do core.mob_remove(a.id) end
    actors, after = {}, {}
    big.stage, big.n, prize = "", 0, false
    hush()
    for _, l in lumps do B.tells(I, `crip_via\t{l.n}`) end
    lumps = {}
end
local function stands(who: string, x: number, z: number)
    local a = actors[who]
    if a then core.mob_place(a.id, X + x, G + P.HIGH, z) end
end
local function comes(): boolean
    for _, who in { "pepe", "bruno" } do
        local at = if who == "pepe" then P.PEPE else P.BRUNO
        local id = core.spawn_mob("soglia:" .. who, X + at[1], G + P.HIGH, at[2])
        if id == 0 then
            clears()
            return false
        end
        core.mob_undying(id, true)
        actors[who] = { id = id, face = F.new(id, who), up = if who == "pepe" then 1.1 else 1.6 }
    end
    return true
end

-- The portal up to the hanging pieces: open only while the powder falls there.
local function gates(open: boolean)
    if open == gate then return end
    gate = open
    local ax, az, bx, bz = X + P.IN[1] + 0.5, P.IN[2] + 0.5, X + P.OUT[1] + 0.5, P.OUT[2] + 0.5
    if open then
        local a = core.portal_open(ax, G + 3, az, 0, -1, 0, 1.5, 2, 1)
        local b = core.portal_open(bx, G + P.UP + 3, bz, 0, 1, 0, 1.5, 2, 1)
        if a >= 0 and b >= 0 then core.portal_link(a, b) end
    else
        core.portal_close(ax, G + 3, az)
        core.portal_close(bx, G + P.UP + 3, bz)
    end
end
-- Powder asked for again, for this round.
local function begins(first: boolean)
    got, fallen, cracks, heat = 0, 0, 0, 0
    local r = round()
    K.late = 0
    if prize then prize, got, fallen = false, 1, 1 end
    goes("polvere")
    if r == 1 and first then
        pcall(core.event.emit, "miccia:asks", { place = "soglia", players = table.concat(B.there(I) :: { any }, ",") })
        says(0.6, "pepe", "happy", `Prova numero <{number}>! Mi serve polvere nera. Quella roba viola ne perde a pezzi!`)
        says(0, "bruno", "plain", "Tu colpisci i solchi. Noi stiamo qui. Fermi.")
    elseif r == 2 and first then
        says(0.4, "bruno", "scared", "Sale la lava. Su una tomba, presto.")
        next_tide = T + 4
    elseif r == 3 and first then
        says(0.4, "pepe", "scared", "La polvere cade lassù! Bruno, sono le stanze di prova?")
        says(0, "bruno", "plain", "Un pezzo. Il portale porta su.")
    end
end

-- One of them comes off the shell: on what hangs over the crypt, or on the ground.
local function drops(high: boolean)
    names += 1
    local l = { n = names, x = 0, y = 1, z = 0, t = T + 1.4, by = 0 }
    if high then
        local at = P.PIECES[fallen]
        l.x, l.y, l.z = at[1], at[2] + 1, at[3]
    else
        for _ = 1, 30 do
            local a, d = math.random() * math.pi * 2, 6 + math.random() * 12
            l.x, l.z = math.cos(a) * d, math.sin(a) * d
            if l.z < 9 and core.get_block(X + l.x // 1, G, l.z // 1) ~= 0 and core.get_block(X + l.x // 1, G + 1, l.z // 1) == 0 and not P.pool(l.x // 1, l.z // 1) then break end
        end
    end
    table.insert(lumps, l)
    shows(l)
    B.sound(I, "ferita")
end

-- What is done to the seams, or to the echo.
function K.cracks(n: number)
    if phase ~= "polvere" or fallen >= LUMPS then return end
    cracks += n
    if cracks < K.need() then return end
    cracks = 0
    fallen += 1
    drops(round() == 3)
end
local function bang()
    B.tells(I, string.format("crip_botto\t%.1f\t%.1f\t%.1f", X + P.SHELL[1], G + P.SHELL[2], P.SHELL[3]))
    B.sound(I, "botto")
    B.sound(I, "crollo")
    B.bares(I)
end
local function bomb(x: number, y: number, z: number, tx: number, ty: number, tz: number, secs: number)
    B.tells(I, string.format("crip_bomba\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.2f", X + x, G + y, z, X + tx, G + ty, tz, secs))
    sound("lancio", x, y, z)
end
-- What Pepe looks at while he throws, and until when.
local aim: { number }? = nil
local function throws(tx: number, ty: number, tz: number, secs: number)
    local dx, dz = tx - P.PEPE[1], tz - P.PEPE[2]
    local far = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    aim = { tx, tz, T + 1.2 }
    core.mob_act(actors.pepe.id, "bom_lancia", "soglia:bomba")
    later(0.4, function()                      -- the top of the swing
        core.mob_act(actors.pepe.id, "bom_lancia")
        bomb(P.PEPE[1] + dx / far * 0.35, P.HIGH + 1.2, P.PEPE[2] + dz / far * 0.35, tx, ty, tz, secs)
    end)
    later(1.2, function() if big.stage == "" then core.mob_act(actors.pepe.id, "") end end)
end
-- The bomb is ready, and Bruno's way too if it takes one.
local function fires()
    goes("va")
    hush()
    local s, r = P.SHELL, round()
    if r == 1 then
        says(0, "pepe", "happy", "Accesa! Giù la testa!")
        throws(s[1], s[2], s[3], 1.7)
        later(2.0, bang)
    elseif r == 2 then
        rift(1, true, P.RIFT[1], P.RIFT[2], P.RIFT[3])
        rift(2, true, s[1], s[2], s[3])
        says(0.3, "pepe", "happy", "Consegna a domicilio!")
        later(0.9, function() throws(P.RIFT[1], P.RIFT[2], P.RIFT[3], 0.4) end)
        later(1.7, function() rift(1, false, 0, 0, 0) end)
        later(2.6, function()
            rift(2, false, 0, 0, 0)
            bang()
        end)
    else
        says(0, "pepe", "scared", "È chiuso da tutte le parti. Da qui non ci passa. Entro io.")
        says(0, "bruno", "sad", "Ti farai male, Pepe.")
        says(0, "pepe", "happy", "Questa volta no!")
        says(0, "bruno", "plain", "No. Questa volta vado io.")
        later(9.2, function()
            core.mob_act(actors.pepe.id, "")
            core.mob_act(actors.bruno.id, "run", "soglia:bomba")
            rift(1, true, P.RIFT[1], P.RIFT[2], P.RIFT[3])
            core.mob_goto(actors.bruno.id, math.floor(X + P.RIFT[1]), G + P.HIGH, math.floor(P.RIFT[3]))
            F.feel(actors.pepe.face, "scared", 0)
        end)
        later(11.2, function()
            stands("bruno", P.RIFT[1], -400)
            rift(1, false, 0, 0, 0)
            B.tells(I, "crip_dentro\t1")
        end)
        later(11.6, function() says(0, "pepe", "scared", "Bruno? Bruno, vieni fuori!") end)
        later(14.4, function()
            B.tells(I, "crip_dentro\t0")
            bang()
        end)
        later(15.4, function()
            rift(1, true, P.RIFT[1], P.RIFT[2], P.RIFT[3])
            stands("bruno", P.BRUNO[1], P.BRUNO[2])
            core.mob_act(actors.bruno.id, "")
            says(0, "bruno", "happy", "L'ho accesa io. Faceva caldo.")
            says(0, "pepe", "happy", "Ha funzionato! Bruno, ha funzionato davvero!")
        end)
        later(16.4, function() rift(1, false, 0, 0, 0) end)
    end
end
-- ------------------------------------------------ the big one
local function stage(name: string)
    big.stage, big.t = name, T
end
local function acts(who: string, clip: string, held: string?)
    local a = actors[who]
    if a then core.mob_act(a.id, clip, held or "") end
end
local function at(who: string, x: number, z: number, tx: number, tz: number)
    local a = actors[who]
    if a == nil then return end
    core.mob_place(a.id, X + x, G + P.HIGH, z)
    core.mob_face(a.id, X + tx, tz)
end
local function tells_big() B.tells(I, string.format("crip_monta\t%d\t%d", if big.stage == "monta" then 1 else 0, big.n)) end
local function builds()
    if actors.pepe == nil then return end
    stage("monta")
    big.from, big.held, big.fell = T, 0, big.n
    tells_big()
    acts("pepe", "bom_martella", "soglia:mazzuolo")
    acts("bruno", "")
end
local function falls()
    stage("cade")
    B.holds(I, P.BOOMS[#P.BOOMS] + 2)
    B.waits(I, P.BOOMS[#P.BOOMS] + 6)
    B.alone(I, P.BOOMS[#P.BOOMS] + 6)
    B.tells(I, string.format("crip_cade\t%.2f", T))
    K.late = 4.6
    hush()
    says(0.2, "pepe", "happy", "Eccola! Bruno, apri. L'accendo io.")
    says(0, "bruno", "plain", "No. L'accende chi ha ancora le sopracciglia.")
    says(0.4, "pepe", "scared", "Si è accesa da sola.")
    says(0, "bruno", "plain", "Giù.")
    acts("pepe", "bom_esulta")
    acts("bruno", "bom_apre")
    later(1.4, function() acts("bruno", "") end)
    later(P.DOOR, function() sound("portale", P.BOMB[1], 2, P.BOMB[2]) end)
    later(P.FALL, function() sound("portale", P.SHAFT[1], 8, P.SHAFT[2]) end)
    later(2.4, function()
        acts("pepe", "bom_tira_a")
        acts("bruno", "bom_tira_b")
    end)
    for k = 0, 9 do later(P.FALL + P.FALLS * math.sqrt((k + 1) / 11), function() sound("gust", P.SHAFT[1], 6, P.SHAFT[2]) end) end
    later(P.LIT, function()
        sound("lancio", P.SHAFT[1], 8, P.SHAFT[2])
        acts("pepe", "bom_guarda")
        acts("bruno", "bom_guarda")
    end)
    later(P.FALL + P.FALLS - 0.2, function()
        acts("pepe", "bom_riparo")
        acts("bruno", "bom_riparo")
    end)
    for k, when in P.BOOMS do
        later(when, function()
            if big.stage ~= "cade" then return end
            B.sound(I, if k == 1 then "lamiera_urto" else "botto")
            B.core(I, 1)
        end)
    end
end
-- It goes off with the act, whatever ended it.
local function booms()
    stage("botto")
    big.n = 0
    B.tells(I, string.format("crip_scoppia\t%.2f", T))
    B.sound(I, "cannonata")
    B.sound(I, "crollo")
    acts("pepe", "bom_vola")
    acts("bruno", "bom_vola")
    local pepe = actors.pepe
    if pepe then core.mob_wear(pepe.id, 3, SOOT) end
    later(2.15, function()
        acts("pepe", "bom_tossisce")
        acts("bruno", "bom_tossisce")
    end)
    later(3.8, function() acts("pepe", "bom_esulta") end)
    later(5.6, function()
        big.stage = ""
        for who in actors do acts(who, "") end
        at("pepe", P.PEPE[1], P.PEPE[2], 0, 0)
        at("bruno", P.BRUNO[1], P.BRUNO[2], 0, 0)
    end)
end
-- Where they are meanwhile, and what they look at.
local function works()
    local k = T - big.t
    local bx, bz = P.BOMB[1], P.BOMB[2]
    if big.stage == "monta" then
        at("pepe", bx, 12.45, bx, bz)
        at("bruno", 15.3, 12.8, bx, bz)
        if big.fell < 3 and T > big.from + 0.8 * (big.fell - big.n + 1) and T > big.held - 6 then
            big.fell += 1
            drops(false)
        end
        -- The core waits for it, but not for ever.
        if T > big.held and T - big.from < 42 then
            big.held = T + 4
            B.holds(I, 7)
        end
    elseif big.stage == "cade" then
        if k < 2.3 then
            at("pepe", bx - 0.6, 12.6, bx, bz)
            at("bruno", bx + 0.8, 12.6, bx, bz)
        elseif k < P.LIT then
            at("pepe", 13.2, 13.2, 20, 13.2)
            at("bruno", 14.12, 13.2, 8, 13.2)
        else
            at("pepe", 13.0, 13.2, P.SHAFT[1], P.SHAFT[2])
            at("bruno", 14.3, 13.2, P.SHAFT[1], P.SHAFT[2])
        end
    else
        at("pepe", 13.0, 13.2, P.HEART[1], P.HEART[3])
        at("bruno", 14.3, 13.2, P.HEART[1], P.HEART[3])
    end
end
-- Nobody gets at the core while it is in there: it is seen to.
function K.reaches(_x: number, _y: number, _z: number): boolean return big.stage ~= "cade" end

-- The core is bare: by the bomb, or by a command.
function K.opened()
    if phase ~= "va" then after = {} end
    goes("aperto")
    local pepe = actors.pepe
    if round() < 3 and pepe then
        F.feel(pepe.face, "happy", 0)
        core.mob_wear(pepe.id, 3, SOOT)
    end
    -- (The third time Bruno has to come out of there first.)
    later(if round() == 3 then 5.5 else 0.3, function()
        if not B.bare(I) then return end
        says(0, "pepe", "happy", "Si è aperto! Altra polvere, presto: faccio quella grande!")
        says(0, "bruno", "scared", "Grande quanto?")
        says(0, "pepe", "happy", "Formato famiglia!")
        builds()
    end)
end
local was = 1
function K.hidden()
    local r = round()
    if big.stage == "cade" then
        prize, after = true, {}
        hush()
        says(2.4, "pepe", "happy", `Ha funzionato! Prova numero <{number}>: riuscita!`)
        says(0, "bruno", "plain", "Non ci sento più da un orecchio.")
        booms()
    elseif big.stage == "monta" then
        -- What is in it stays in it.
        big.stage = ""
        tells_big()
        for who in actors do acts(who, "") end
        for _, l in lumps do B.tells(I, `crip_via\t{l.n}`) end
        lumps = {}
        says(0, "pepe", "sad", "Non ho finito! La tengo da parte per la prossima.")
    elseif r == was then
        says(0, "pepe", "sad", "...Quasi.")
        says(0, "bruno", "plain", "Quasi. Di nuovo.")
    end
    begins(r ~= was)
    was = r
end
function K.closed()
    goes("fine")
    after = {}
    hush()
    for _, l in lumps do B.tells(I, `crip_via\t{l.n}`) end
    lumps = {}
    gates(false)
    for _, p in B.there(I) do pcall(core.event.emit, "miccia:met", { player = p, place = "soglia" }) end
    if actors.pepe == nil then return end
    local long = 0.0
    if big.stage == "cade" then
        says(2.4, "pepe", "happy", `Ha funzionato! Prova numero <{number}>: riuscita!`)
        says(0, "bruno", "plain", "Non ci sento più da un orecchio.")
        booms()
        long = 5.8
    end
    later(long, function()
        big.stage = ""
        rift(1, true, P.RIFT[1], P.RIFT[2], P.RIFT[3])
        for _, a in actors do
            core.mob_act(a.id, "")
            F.feel(a.face, "happy", 0)
            core.mob_goto(a.id, math.floor(X + P.RIFT[1]), G + P.HIGH, math.floor(P.RIFT[3]))
        end
    end)
    later(long + 2.4, function()
        for _, a in actors do core.mob_place(a.id, X + P.RIFT[1], G + P.HIGH, -400) end
        rift(1, false, 0, 0, 0)
    end)
    later(long + 4.5, clears)
end
function K.resets()
    if B == nil then return end
    clears()
    gates(false)
    phase, was, empty = "", 1, 0
end

-- Where the echo goes instead of after a player: Bruno, while his way warms up.
function K.lure(): (number?, number?)
    if phase == "scalda" and round() > 1 and actors.bruno then return X + P.UNDER[1], P.UNDER[2] end
    return nil, nil
end
function K.caught()
    if phase ~= "scalda" then return end
    heat = math.max(0, heat - 4)
    F.feel(actors.bruno.face, "scared", 40)
    B.sound(I, "ferita")
    hush()
    says(0, "bruno", "scared", "Mi ha spento il congegno. Tienila lontana!")
    sends()
end

local function carries()
    for k = #lumps, 1, -1 do
        local l = lumps[k]
        if l.by > 0 then
            local x, y, z = core.player_pos(l.by)
            if x == nil or M.where(x) ~= I or y < G - 3 then
                -- Whoever had it has fallen: it is back where it was.
                l.by, l.t = 0, T + 0.5
                shows(l)
            elseif (x - X - 14) ^ 2 + (z - 15.5) ^ 2 < 30 and y < G + 7 then
                table.remove(lumps, k)
                B.tells(I, `crip_via\t{l.n}`)
                got += 1
                sound("nocciolo", 14, 4, 17)
                B.tells(I, "crip_dentro_pentola")
                if phase == "aperto" then
                    got -= 1
                    big.n += 1
                    tells_big()
                    if big.n >= LUMPS then falls() else
                        says(0, if big.n == 1 then "pepe" else "bruno", "happy", if big.n == 1 then "Bella! Tenetevi forte: cresce." else "Pepe, non passa più dalla porta.")
                    end
                    return
                end
                if got >= LUMPS then
                    core.mob_act(actors.pepe.id, "", "soglia:bomba")
                    says(0, "pepe", "happy", "E tre! È pronta. Credo.")
                    if round() == 2 then says(0, "bruno", "plain", "Un attimo. Si deve scaldare.")
                    elseif round() == 3 then says(0, "bruno", "plain", "Scaldo il congegno. Tieni lontana quella cosa.") end
                    heat = 0
                    goes("scalda")
                else
                    says(0, "pepe", "happy", if got == 1 then "Uno! Ancora due." else "Due! Bruno, non starnutire.")
                    sends()
                end
            end
        elseif T > l.t then
            for _, p in B.there(I) do
                local x, y, z = core.player_pos(p)
                if x == nil or (x - X - l.x) ^ 2 + (z - l.z) ^ 2 > 3 or math.abs(y - G - l.y) > 2.5 then continue end
                local n = 0
                for _, o in lumps do if o.by == p then n += 1 end end
                if n >= HOLDS then continue end
                l.by = p
                sound("colpo", l.x, l.y, l.z)
                shows(l)
                break
            end
        end
    end
end
local function burns(list: { number })
    local up = P.tide(T - tide_at)
    for _, p in list do
        local x, y, z = core.player_pos(p)
        if x == nil then continue end
        if y < G + 1.3 and P.pool(math.floor(x - X), math.floor(z)) or up > 0 and y < G + 0.85 + up then
            core.player_launch(p, 0, 8, 0, 0.8)
            B.hurts(p, 3)
        end
    end
end

local sweep = 0.0
local function talks()
    local faces = {}
    for _, a in actors do table.insert(faces, a.face) end
    F.tick(faces)
    local s = said[1]
    if s and T >= s.t then
        table.remove(said, 1)
        local a = actors[s.who]
        if a then
            F.feel(a.face, s.look, 80)
            F.talk(a.face, math.min(50, 10 + #s.text // 2))
            local x, y, z = core.mob_pos(a.id)
            if s.voice and x then core.play_sound("soglia:" .. s.voice, x, y + a.up, z) end
        end
        B.tells(I, `dice\t{if s.who == "pepe" then "Pepe" else "Bruno"}: «{s.text}»`)
    end
end
function K.tick(t: number, dt: number, battle: Battle)
    T, B = t, battle
    for k = #after, 1, -1 do
        local a = after[k]
        if a and T >= a.t then
            table.remove(after, k)
            a.run()
        end
    end
    if big.stage ~= "" and actors.pepe then works() end
    if phase == "fine" then
        if big.stage ~= "" then talks() end
        return
    end
    local list = B.there(I)
    for _, p in list do core.no_fall(p, 1) end   -- the way down with a lump is a jump
    if #list == 0 or not B.open(I) then
        empty += dt
        if empty > 5 and phase ~= "" then
            clears()
            gates(false)
            phase = ""
        end
        return
    end
    empty = 0
    if actors.pepe == nil or core.mob_pos(actors.pepe.id) == nil then
        clears()
        if not comes() then return end
        was = round()
        begins(true)
    end
    talks()
    local r = round()
    gates(r == 3 and (phase == "polvere" or phase == "scalda"))
    -- The lava rises in the second round, whatever else is on.
    if r == 2 and T > next_tide and big.stage ~= "cade" then
        next_tide, tide_at = T + 17, T
        B.tells(I, "colpo\tLa lava sale: su una tomba!")
        B.sound(I, "avviso")
        sends()
    end
    burns(list)
    carries()
    if phase == "scalda" then
        heat += if r == 1 then dt * 3 else dt
        if heat >= HEAT then fires() end
    end
    if aim and actors.pepe then
        core.mob_face(actors.pepe.id, X + aim[1], aim[2])
        if T > aim[3] then aim = nil end
    end
    sweep -= dt
    if sweep > 0 then return end
    sweep = 0.5
    sends()
    -- Looking at whoever is nearest, or at the shell.
    for who, a in actors do
        if big.stage ~= "" then break end
        if core.mob_going(a.id) then continue end
        if who == "pepe" and aim then continue end
        local x, _, z = core.mob_pos(a.id)
        local fx, fz, best = X, -50, 81
        for _, p in list do
            local px, _, pz = core.player_pos(p)
            if x and px and (px - x) ^ 2 + (pz - z) ^ 2 < best then fx, fz, best = px, pz, (px - x) ^ 2 + (pz - z) ^ 2 end
        end
        core.mob_face(a.id, fx, fz)
    end
    for _, l in lumps do shows(l) end
end
return K
