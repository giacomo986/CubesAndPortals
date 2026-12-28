--!strict
-- The islands' battle, on the server (isole_pianta.luau: where things are;
-- isole_schermo.luau: what is seen of it). It is fought in the air: whoever
-- steps off opens a wing, the currents throw them up, and the back of the hand
-- is the sky. Cracked enough it opens, and the core is bare for four hits. Three
-- times, each its own way:
--
--   1  the owl men's four lightning rods: each one touched lets the storm through
--      and into the hand, and then its island comes down;
--   2  the Manta, who never attacked anybody, lets herself be ridden: through the
--      clouds that hold the lightning, and with it against the hand;
--   3  from under it is shut, but the palm has a crack: higher than it, on her,
--      and down on the crack in a dive.
--
-- And with the core bare there is the eye of the cyclone: on the Manta, round the hand through six charged clouds, each nearer than
-- the last and higher. Her pack comes; the wind takes up the islands that came down and throws them at the core; and whoever is up
-- there goes down on it with all that lightning.
--
-- Whoever falls out of the world is caught.
local C = require("./corpo")
local L = require("./layout")
local M = require("./mondi")
local P = require("./isole_pianta")
local W = {}
local I, G = P.I, L.G
local X = M.LIST[I].x
W.I = I
W.PER = 4                                   -- hits on the core each time it is open
W.late = 0.0
W.title = "fulmini"
local NEED = 100
local AGAIN = 12.0                          -- till a cloud is charged anew
local FOOT, WING, RIDES = 0, 1, 2           -- how a player goes

core.register_model("soglia:manta", "manta.gltf")
core.register_model("soglia:monte", "monte.gltf")
core.register_mob("soglia:gufo", core.register_model("soglia:owlman", "owlman.gltf"), 1000, 2.2, "worker", 0, 1.6, 1, "", 1, 0, true, 0, false, "soglia:never")
core.register_mob("soglia:gufo_vola", core.register_model("soglia:owlman_vola", "owlman.gltf"), 1000, 6, "worker", 0, 1.6, 1, "", 1, 0, false, 1, false, "soglia:never")
core.register_mob("soglia:vento", core.register_model("soglia:squall", "squall.gltf"), 14, 5, "worker", 0, 1.6, 1.2, "", 1, 0, false, 2.5, false, "soglia:never")

type Battle = {
    there: (i: number) -> { number }, tells: (i: number, text: string) -> (), sound: (i: number, name: string) -> (),
    hurts: (p: number, n: number) -> (), bares: (i: number) -> (), points: (i: number) -> number, count: () -> number, open: (i: number) -> boolean,
    core: (i: number, n: number) -> (), holds: (i: number, secs: number) -> (), waits: (i: number, secs: number) -> (), alone: (i: number, secs: number) -> (),
}
type Flyer = { how: number, hold: number, stands: number, rod: number, charged: boolean, vx: number, vy: number, vz: number, x: number, y: number, z: number, seen: boolean, turned: number }
type Squall = { id: number, x: number, y: number, z: number, away: number }
type Bolt = { x: number, y: number, z: number, t: number }
local B: Battle
local T = 0.0
local phase = ""                            -- "", "lotta", "aperto", "fine"
local cracks, empty, was = 0.0, 0.0, 1
local fly: { [number]: Flyer } = {}
local lit = { 0.0, 0.0, 0.0, 0.0 }          -- when each rod caught, 0 not yet
local full = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 }   -- when each cloud is charged (again)
local work: { { number } } = {}             -- cells to put down or take away: x, y, z, block, not before
local dived, next_wind = 0.0, 0.0
local owls: { number } = {}
local flying: { { id: number, a: number, cool: number } } = {}
local winds: { Squall } = {}
local bolts: { Bolt } = {}
local said: { { t: number, who: string, text: string } } = {}
local spoken = 0.0
local after: { { t: number, run: () -> () } } = {}
-- The eye. k: the cloud that is next, 7 once all are done; at: since when; hurled: how many islands; done: someone has dived.
local eye = { k = 1, at = 0.0, since = 0.0, hurled = 0, done = false }
local prize = false                         -- the act after this one is half done

function W.mine(id: number): boolean
    local kind = core.mob_kind(id)
    return kind == "soglia:gufo" or kind == "soglia:gufo_vola" or kind == "soglia:vento"
end
local function round(): number return math.clamp(B.points(I) // W.PER + 1, 1, 3) end
function W.need(): number return NEED end
function W.cracked(): number return cracks end
local function rides(): number
    local n = 0
    for _, f in fly do if f.how == RIDES then n += 1 end end
    return n
end
local function waits(): boolean return phase ~= "" and phase ~= "fine" and (round() >= 2 or phase == "aperto") and (rides() == 0 or #B.there(I) > rides()) end
local function sends()
    for _, p in B.there(I) do
        local f = fly[p]
        core.net.send(p, string.format("isole\t%s\t%d\t%.1f\t%.1f\t%.1f\t%.1f\t%d\t%d\t%d", phase, round(), lit[1], lit[2], lit[3], lit[4],
            if f then f.how else 0, if f and f.charged then 1 else 0, if waits() then 1 else 0))
        core.net.send(p, string.format("isole_nubi\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f", full[1], full[2], full[3], full[4], full[5], full[6]))
    end
end
local function goes(to: string)
    phase = to
    sends()
end
local function says(wait: number, text: string)
    spoken = math.max(T, spoken) + wait
    table.insert(said, { t = spoken, who = "Un uomo gufo", text = text })
    spoken += 3.0
end
local function hush() said, spoken = {}, 0 end
local function later(secs: number, run: () -> ()) table.insert(after, { t = T + secs, run = run }) end
local function sound(name: string, x: number, y: number, z: number) core.play_sound("soglia:" .. name, X + x, G + y, z) end

-- ------------------------------------------------ how one goes
local function flyer(p: number): Flyer
    local f = fly[p]
    if f == nil then
        f = { how = FOOT, hold = 0, stands = 0, rod = 0, charged = false, vx = 0, vy = 0, vz = 0, x = 0, y = 0, z = 0, seen = false, turned = 0 }
        fly[p] = f
    end
    return f
end
local function takes(p: number, how: number)
    local f = flyer(p)
    if f.how == how then return end
    f.how = how
    if core.player_pos(p) == nil then return end   -- gone altogether
    core.body_glide(p, how ~= FOOT)
    core.body_balloon(p, how == RIDES)
    core.player_wear(p, 8, if how == WING then core.model_id("glider:storm_wing") else 0)
    core.player_clip(p, if how == WING then "glide" else "")
    if how ~= RIDES then f.charged = false end
    sends()
end
local function mounts(p: number)
    takes(p, RIDES)
    flyer(p).hold = T + 1.2
    core.player_launch(p, 0, 11, -5, 0.9)
    local x, y, z = core.player_pos(p)
    if x then core.play_sound("soglia:manta_say", x, y, z) end
end
-- Off the bottom of the world: true if it has been seen to.
function W.falls(p: number): boolean
    if phase == "" or phase == "fine" then return false end
    if round() >= 2 then
        mounts(p)
        core.player_launch(p, 0, 16, 0, 1.5)
        core.net.send(p, "dice\tLa Manta passa sotto e ti prende al volo.")
        return true
    end
    takes(p, FOOT)
    core.player_place(p, X + 0.5, G + 1.2, 19.5, 0, 0.1, -1)
    B.hurts(p, 3)
    core.net.send(p, "dice\tUn uomo gufo: «Hoo. Preso. La prossima volta guardate dov'è il vento.»")
    return true
end
local function goes_about(p: number, dt: number)
    local x, y, z = core.player_pos(p)
    if x == nil then return end
    local f = flyer(p)
    if f.seen and dt > 0 then
        local k = math.min(1, dt * 8)
        f.vx += ((x - f.x) / dt - f.vx) * k
        f.vy += ((y - f.y) / dt - f.vy) * k
        f.vz += ((z - f.z) / dt - f.vz) * k
    end
    f.x, f.y, f.z, f.seen = x, y, z, true
    core.no_fall(p, 3)
    local lx = x - X
    -- She goes no further than the storm does.
    local out = math.sqrt(lx * lx + z * z)
    if f.how == RIDES and (out > P.FAR or y > G + P.HIGH) and T > f.turned then
        f.turned = T + 0.5
        core.player_launch(p, -lx / math.max(out, 1) * 14, if y > G + P.HIGH then -8 else 0, -z / math.max(out, 1) * 14, 0.8)
    end
    local ground = core.raycast(x, y + 0.5, z, 0, -1, 0, 5) ~= nil
    local touches = ground and core.raycast(x, y + 0.5, z, 0, -1, 0, 0.75) ~= nil
    if f.how == RIDES then
        if T > f.hold and (touches or core.player_crouching(p)) then
            takes(p, if ground then FOOT else WING)
            f.hold = T + 2
            return
        end
    else
        if not ground and f.how == FOOT then takes(p, WING)
        elseif touches and f.how == WING then takes(p, FOOT) end
        if T > f.hold and waits() and (lx - P.WAIT[1]) ^ 2 + (z - P.WAIT[3]) ^ 2 < 36 and math.abs(y - G - P.WAIT[2]) < 6 then
            mounts(p)
            return
        end
    end
    -- The currents: with a wing, up to their top.
    if f.how ~= RIDES and y < G + P.WIND_TOP and y > G - 20 then
        for _, w in P.WINDS do
            if (lx - w[1]) ^ 2 + (z - w[2]) ^ 2 < P.WIND_R * P.WIND_R and f.hold < T then
                f.hold = T + 0.2
                core.player_launch(p, 0, 15, 0, 0.5)
                if f.vy < 2 then core.play_sound("soglia:gust", x, y, z) end
                break
            end
        end
    end
end

-- ------------------------------------------------ what cracks it
local function opens()
    if phase ~= "lotta" then return end
    cracks = NEED
    sends()
    B.bares(I)
end
local function cracked(n: number)
    if phase ~= "lotta" then return end
    cracks = math.min(NEED, cracks + n)
    if cracks >= NEED then later(1.0, opens) end
end
local function flash(x: number, y: number, z: number, tx: number, ty: number, tz: number, size: number)
    B.tells(I, string.format("isole_fulmine\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f", x, y, z, tx, ty, tz, size))
    B.sound(I, "thunder")
end
local function body(): (number, number, number, number, number) return M.body(I, { from = 2, form = 2, at = 0, core = B.points(I) }, T) end

-- An island put back, or taken away from its edge inwards.
local function isle(k: number, there: boolean)
    local q = P.RODS[k]
    local list: { { number } } = {}
    P.isle(k, function(x, h, z, name)
        local d = math.sqrt((x - q[1]) ^ 2 + (z - q[2]) ^ 2) / q[4]
        table.insert(list, { X + x, G + h, z, if there then core.node_id("soglia:" .. name) else 0, if there then 0 else T + (1 - math.min(1, d)) * P.FALLS + math.random() * 0.3 })
    end)
    if not there then table.sort(list, function(a: { number }, b: { number }) return a[5] < b[5] end) end
    for _, c in list do table.insert(work, c) end
end
local function works()
    local n = 0
    while n < 260 do
        local c = work[1]
        if c == nil or c[5] > T then break end
        n += 1
        local last = #work
        -- What is taken away goes in its order; what is put back, in any.
        if c[5] > 0 then table.remove(work, 1) else
            work[1] = work[last]
            work[last] = nil
        end
        if core.get_block(c[1], c[2], c[3]) ~= c[4] then core.set_block(c[1], c[2], c[3], c[4]) end
    end
end
local function catches(k: number)
    local since = T
    lit[k] = since
    local q = P.RODS[k]
    local x, y, z = body()
    flash(X + q[1] + 0.5, G + q[3] + 8, q[2] + 0.5, x + (q[1] - 0) * 0.45, y + 3, z + (q[2] + 12) * 0.4, 12)
    local n = 0
    for i = 1, 4 do if lit[i] > 0 then n += 1 end end
    hush()
    says(0.2, if n == 4 then "Tutti e quattro! Si apre!" elseif n == 1 then "Acceso! Via di lì, l'isola non regge!" else "Un altro! Via, che cade!")
    cracked(25)
    later(P.HOLDS, function()
        if phase == "" or lit[k] ~= since then return end
        B.tells(I, `isole_crolla\t{k}`)
        sound("boom", q[1], q[3], q[2])
        isle(k, false)
    end)
    sends()
end
local function rods(p: number, dt: number)
    local f = flyer(p)
    for k, q in P.RODS do
        if lit[k] > 0 then continue end
        if (f.x - X - q[1] - 0.5) ^ 2 + (f.z - q[2] - 0.5) ^ 2 < 9 and math.abs(f.y - G - q[3] - 1) < 2.5 then
            if f.rod ~= k then f.rod, f.stands = k, 0 end
            f.stands += dt
            if f.stands > P.STANDS then
                f.stands, f.rod = 0, 0
                catches(k)
            end
            return
        end
    end
    f.rod, f.stands = 0, 0
end
local function clouds(p: number)
    local f = flyer(p)
    if f.how ~= RIDES then return end
    if not f.charged then
        for k, c in P.CLOUDS do
            if T > full[k] and (f.x - X - c[1]) ^ 2 + (f.y - G - c[2]) ^ 2 + (f.z - c[3]) ^ 2 < (P.CLOUD_R + 1.5) ^ 2 then
                f.charged, full[k] = true, T + AGAIN
                core.play_sound("soglia:scarica", f.x, f.y, f.z)
                if cracks == 0 then
                    hush()
                    says(0, "Siete carichi! Adesso addosso alla mano!")
                end
                sends()
                return
            end
        end
        return
    end
    local dx, dy, dz = core.player_look(p)
    if dx == nil then return end
    local x, y, z, s = body()
    local got, along = C.hits(M.cut(I, { from = 2, form = 2, at = -99, core = 0 }, T), (f.x - x) / s, (f.y + 1.6 - y) / s - C.N / 2, (f.z - z) / s, dx, dy, dz, 26 / s)
    if got == 0 then return end
    f.charged = false
    along *= s
    flash(f.x, f.y, f.z, f.x + dx * along, f.y + 1.6 + dy * along, f.z + dz * along, 9)
    cracked(25)
    sends()
end
local function dives(p: number)
    local f = flyer(p)
    if T < dived or f.vy > -8 then return end
    local x, y, z = body()
    if (f.x - x) ^ 2 + (f.z - z) ^ 2 > P.CROWN_R ^ 2 or math.abs(f.y - y - P.CROWN) > 5 then return end
    dived = T + 2.5
    B.tells(I, string.format("isole_tuffo\t%.1f\t%.1f\t%.1f", x, y + P.CROWN, z))
    B.sound(I, "botto")
    if f.how ~= RIDES then takes(p, RIDES) end
    f.hold = T + 1.5
    core.player_launch(p, 0, 16, 0, 1.2)
    hush()
    says(0.2, if cracks < 50 then "Ha sentito! Ancora una volta, dalla stessa crepa!" else "La crepa cede! State pronti!")
    cracked(50)
    sends()
end
-- ------------------------------------------------ the eye of the cyclone
local function storm()
    B.tells(I, string.format("isole_occhio\t%d\t%.2f\t%d", eye.k, eye.at, if eye.done then 1 else 0))
end
local function left(): number return W.PER - B.points(I) % W.PER end
local function circles(list: { number })
    if phase ~= "aperto" or eye.done then return end
    if eye.k <= #P.EYE then
        -- It stays open as long as somebody is at it, and for as long as it takes to get on her.
        if T - eye.at < P.PATIENCE and T - eye.since < 80 then B.holds(I, 3) end
        local gx, gy, gz = P.eye(eye.k)
        for _, p in list do
            local f = flyer(p)
            if f.how ~= RIDES or (f.x - X - gx) ^ 2 + (f.y - G - gy) ^ 2 + (f.z - gz) ^ 2 > P.EYE_R * P.EYE_R then continue end
            eye.k += 1
            eye.at = T
            f.charged = true
            core.play_sound("soglia:scarica", f.x, f.y, f.z)
            B.sound(I, "manta_say")
            if eye.k <= #P.EYE then
                -- The wind is going the same way.
                local nx, ny, nz = P.eye(eye.k)
                local dx, dy, dz = X + nx - f.x, G + ny - f.y, nz - f.z
                local d = math.max(1, math.sqrt(dx * dx + dy * dy + dz * dz))
                core.player_launch(p, dx / d * 24, dy / d * 24 + 2, dz / d * 24, 1.0)
            end
            hush()
            if eye.k == 2 then says(0, "Il vento gira con voi! Avanti, più stretti!")
            elseif eye.k == 4 then says(0, "Hoo! Ha chiamato le altre. Arriva il branco!")
            elseif eye.k == 7 then
                eye.hurled = 0
                B.holds(I, P.DIVES + 16)
                B.waits(I, P.DIVES + 18)
                B.alone(I, P.DIVES + 16)
                core.player_launch(p, 0, 14, 0, 1.0)
                B.sound(I, "thunder")
                says(0.1, "Quelle sono le nostre isole! Le tira su!")
            end
            sends()
            storm()
            break
        end
        return
    end
    while eye.hurled < 4 and T >= eye.at + P.HURLS[eye.hurled + 1] do
        eye.hurled += 1
        B.sound(I, "botto")
        sound("boom", 0, 60, -12)
        -- All of it but one, between them.
        local n = left() - 1
        if eye.hurled == 2 then n = (n + 1) // 2 elseif eye.hurled ~= 4 then n = 0 end
        if n > 0 then B.core(I, n) end
        if phase ~= "aperto" then return end
        if eye.hurled == 4 then
            hush()
            says(0, "Adesso voi! Giù a picco, col fulmine addosso!")
        end
    end
    if T < eye.at + P.DIVES then return end
    local x, y, z = body()
    for _, p in list do
        local f = flyer(p)
        if f.how ~= RIDES or f.vy > -8 or (f.x - x) ^ 2 + (f.z - z) ^ 2 > P.MOUTH ^ 2 or math.abs(f.y - y - P.CORE_UP - P.DEPTH) > 11 then continue end
        eye.done, eye.at = true, T
        f.charged = false
        W.late = 4.5
        storm()
        B.tells(I, string.format("isole_tuffo\t%.1f\t%.1f\t%.1f", x, y + P.CORE_UP, z))
        B.sound(I, "cannonata")
        B.sound(I, "thunder")
        f.hold = T + 2.5
        core.player_launch(p, 0, 20, 0, 1.6)
        prize = true
        later(0.25, function() if phase == "aperto" then B.core(I, left()) end end)
        return
    end
end
function W.cracks(_: number) end            -- its seams are out of reach of a shot: it is the storm's to crack

-- ------------------------------------------------ how it goes
local function clears()
    for _, id in owls do core.mob_remove(id) end
    for _, o in flying do core.mob_remove(o.id) end
    for _, s in winds do core.mob_remove(s.id) end
    owls, flying, winds, bolts, after = {}, {}, {}, {}, {}
    for p in fly do takes(p, FOOT) end
    fly = {}
    hush()
end
local function comes(): boolean
    for _, m in { { -4.5, 9.5 }, { 4.5, 9.5 }, { 7.5, 21.5 } } do
        local id = core.spawn_mob("soglia:gufo", X + m[1], G + 1.05, m[2])
        if id == 0 then
            clears()
            return false
        end
        core.mob_undying(id, true)
        table.insert(owls, id)
    end
    for k = 1, 2 do
        local id = core.spawn_mob("soglia:gufo_vola", X + 0.5, G + 10, 12)
        if id == 0 then continue end
        core.mob_undying(id, true)
        core.mob_act(id, "glide")
        table.insert(flying, { id = id, a = k * math.pi, cool = 0 })
    end
    return true
end
local function begins(first: boolean)
    cracks, dived, bolts = 0, 0, {}
    W.late = 0
    local ahead = prize and round() > 1
    prize = false
    if ahead then cracks = 50 end
    lit, full = { 0, 0, 0, 0 }, { 0, 0, 0, 0, 0, 0 }
    local r = round()
    for _, f in fly do f.charged = false end
    work = {}
    -- The four are there for the first act, and gone for the rest.
    for k = 1, 4 do
        if r == 1 then isle(k, true)
        elseif first then isle(k, false) end
    end
    goes("lotta")
    if not first then return end
    hush()
    if r == 1 then
        says(0.5, "Hoo. Il cielo è diventato una mano.")
        says(0, "Quattro parafulmini, su quattro isole: toccateli, e il fulmine la buca.")
        says(0, "Buttatevi. Qui il vento vi tiene.")
    elseif r == 2 then
        says(0.4, "Le isole sono finite. Resta lei.")
        says(0, "Non ha mai attaccato nessuno: difendeva casa. Adesso vi lascia salire.")
        says(0, if ahead then "Quel tuffo l'ha già aperta a metà! Nelle nubi cariche, poi addosso alla mano!" else "Passate nelle nubi cariche, poi addosso alla mano!")
    else
        says(0.4, "Da sotto è chiusa. Ma nel palmo ha una crepa.")
        says(0, if ahead then "Ne basta uno: il vostro fulmine è ancora lì dentro. Poi giù, a picco." else "Salite più in alto di lei. Poi giù, a picco.")
    end
end
function W.opened()
    bolts = {}
    goes("aperto")
    hush()
    says(0.4, if round() >= 2 then "È aperta! La Manta vi porta fin dentro!" else "È aperta! Mirate al nocciolo!")
    says(0, if rides() > 0 then "O giratele intorno, di nube in nube: il ciclone verrà con voi!" else "O saltate sulla Manta, oltre il bordo: ha un'idea!")
    eye = { k = 1, at = T, since = T, hurled = 0, done = false }
    storm()
end
function W.hidden()
    local r = round()
    if r == was then says(0, "Si è richiusa. Il vento no: da capo!") end
    begins(r ~= was)
    was = r
end
function W.closed()
    goes("fine")
    after, bolts = {}, {}
    hush()
    for _, s in winds do core.mob_hurt(s.id, 99, s.x, s.z) end
    local long = if eye.done then 2.0 else 0
    prize = false
    says(1.0 + long, "Hoo. Adesso il cielo è solo cielo.")
    later(4.6 + long, clears)
end
function W.resets()
    if B == nil then return end
    clears()
    phase, was, empty = "", 1, 0
    prize, W.late, eye.k = false, 0, 1
end
function W.lure(): (number?, number?) return nil, nil end
function W.caught() end
-- Its own blow: a bolt that gathers where one is going to be.
function W.blow(list: { number }, hard: number, _: any)
    for _, p in list do
        local f = fly[p]
        if f == nil then continue end
        for n = 0, 1 + hard // 2 do
            later(n * 0.55, function()
                local g = fly[p]
                if g == nil then return end
                local b = { x = g.x + g.vx * 1.1 + (math.random() - 0.5) * 4 * n, y = math.max(G + 1.5, g.y + 1 + math.clamp(g.vy, -8, 8) * 1.1), z = g.z + g.vz * 1.1 + (math.random() - 0.5) * 4 * n, t = T + P.WARN }
                table.insert(bolts, b)
                B.tells(I, string.format("isole_lampo\t%.1f\t%.1f\t%.1f\t%.2f", b.x, b.y, b.z, b.t))
            end)
        end
    end
end
-- The squalls can be shot.
function W.along(x: number, y: number, z: number, dx: number, dy: number, dz: number, far: number): (number?, number)
    local best, at = nil, far
    for _, s in winds do
        local d = (s.x - x) * dx + (s.y + 0.8 - y) * dy + (s.z - z) * dz
        if d > 0 and d < at and (x + dx * d - s.x) ^ 2 + (z + dz * d - s.z) ^ 2 + (y + dy * d - s.y - 0.8) ^ 2 < 1.4 then best, at = s.id, d end
    end
    return best, at
end

local function strikes(list: { number })
    for k = #bolts, 1, -1 do
        local b = bolts[k]
        if T < b.t then continue end
        table.remove(bolts, k)
        core.play_sound("soglia:thunder", b.x, b.y, b.z)
        for _, p in list do
            local f = flyer(p)
            local dx, dy, dz = f.x - b.x, f.y + 0.9 - b.y, f.z - b.z
            if dx * dx + dy * dy + dz * dz > P.BOLT_R * P.BOLT_R then continue end
            core.player_launch(p, math.clamp(dx * 3, -9, 9), 4, math.clamp(dz * 3, -9, 9), 0.8)
            B.hurts(p, 4)
        end
    end
end
-- The squalls: after whoever is nearest, a push and off again.
local function blows(list: { number }, dt: number)
    if phase == "lotta" and round() < 3 and T > next_wind and #winds < 1 + #list + math.min(2, B.count()) then
        next_wind = T + 6
        local f = flyer(list[math.random(#list)])
        local a = math.random() * 2 * math.pi
        local x, y, z = f.x + math.cos(a) * 22, math.max(G + 6, f.y + 6), f.z + math.sin(a) * 22
        local id = core.spawn_mob("soglia:vento", x, y, z)
        if id > 0 then table.insert(winds, { id = id, x = x, y = y, z = z, away = 0 }) end
    end
    for k = #winds, 1, -1 do
        local s = winds[k]
        if core.mob_pos(s.id) == nil then
            table.remove(winds, k)
            core.play_sound("soglia:squall_death", s.x, s.y, s.z)
            continue
        end
        local tx, ty, tz, best, who = X, G + 14, 0, 1e9, 0
        for _, p in list do
            local f = flyer(p)
            local d = (f.x - s.x) ^ 2 + (f.y - s.y) ^ 2 + (f.z - s.z) ^ 2
            if d < best then tx, ty, tz, best, who = f.x, f.y, f.z, d, p end
        end
        local d = math.max(0.1, math.sqrt((tx - s.x) ^ 2 + (ty - s.y) ^ 2 + (tz - s.z) ^ 2))
        local pace = if T < s.away then -4 else 6.2
        s.x += (tx - s.x) / d * pace * dt
        s.y = math.max(G + 1.4, s.y + (ty - s.y) / d * pace * dt)
        s.z += (tz - s.z) / d * pace * dt
        core.mob_place(s.id, s.x, s.y, s.z)
        core.mob_face(s.id, tx, tz)
        if who > 0 and d < 1.9 and T > s.away then
            s.away = T + 2.5
            core.play_sound("soglia:squall_say", s.x, s.y, s.z)
            core.player_launch(who, (tx - s.x) / d * 9, 5, (tz - s.z) / d * 9, 0.8)
            B.hurts(who, 2)
        end
    end
    -- And the owl men on the wing, after the squalls.
    for k, o in flying do
        o.a += dt * 0.42
        local x, y, z = X + math.cos(o.a) * 22, G + 9 + math.sin(T * 0.7 + k) * 2, 6 + math.sin(o.a) * 22
        core.mob_place(o.id, x, y, z)
        core.mob_face(o.id, x - math.sin(o.a) * 5, z + math.cos(o.a) * 5)
        if T < o.cool then continue end
        for _, s in winds do
            if (s.x - x) ^ 2 + (s.y - y) ^ 2 + (s.z - z) ^ 2 < 26 * 26 then
                o.cool = T + 2.2
                B.tells(I, string.format("isole_dardo\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f", x, y + 1, z, s.x, s.y + 0.8, s.z))
                core.mob_hurt(s.id, 4, x, z)
                break
            end
        end
    end
end

local sweep, waves, beats = 0.0, 0.0, 0
function W.tick(t: number, dt: number, battle: Battle)
    T, B = t, battle
    for k = #after, 1, -1 do
        local a = after[k]
        if a and T >= a.t then
            table.remove(after, k)
            a.run()
        end
    end
    local list = B.there(I)
    local here: { [number]: boolean } = {}
    for _, p in list do here[p] = true end
    for p in fly do
        if not here[p] then
            takes(p, FOOT)
            fly[p] = nil
        end
    end
    local s = said[1]
    if s and T >= s.t then
        table.remove(said, 1)
        B.tells(I, `dice\t{s.who}: «{s.text}»`)
    end
    if #list > 0 then works() end
    if phase == "fine" then
        for _, p in list do goes_about(p, dt) end
        return
    end
    if #list == 0 or not B.open(I) then
        empty += dt
        if empty > 5 and phase ~= "" then
            clears()
            phase = ""
        end
        return
    end
    empty = 0
    if #owls == 0 or core.mob_pos(owls[1]) == nil then
        clears()
        if not comes() then return end
        was = round()
        if phase ~= "aperto" then begins(true) end
    end
    local r = round()
    for _, p in list do
        goes_about(p, dt)
        if phase ~= "lotta" then continue end
        if r == 1 then rods(p, dt) elseif r == 2 then clouds(p) else dives(p) end
    end
    circles(list)
    strikes(list)
    blows(list, dt)
    waves -= dt
    if waves <= 0 then
        waves = 5 + math.random() * 5
        local id = owls[math.random(#owls)]
        local x, _, z = core.player_pos(list[math.random(#list)])
        if x then core.mob_face(id, x, z) end
        core.mob_act(id, "wave")
        later(1.6, function() core.mob_act(id, "") end)
    end
    sweep -= dt
    if sweep > 0 then return end
    sweep = 0.1
    -- Whoever rides, for everybody else to see her under them.
    if #list > 1 then
        for p, f in fly do
            if f.how ~= RIDES then continue end
            local lx, ly, lz = core.player_look(p)
            for _, q in list do
                if q ~= p and lx then core.net.send(q, string.format("isole_via\t%d\t%.1f\t%.1f\t%.1f\t%.2f\t%.2f", p, f.x, f.y, f.z, math.atan2(lx, -lz), math.asin(math.clamp(ly, -1, 1)))) end
            end
        end
    end
    beats += 1
    if beats % 5 == 0 then sends() end
end
return W
