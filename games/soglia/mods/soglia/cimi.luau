--!strict
-- The graveyard's battle, on the server (cimi_pianta.luau: its ground;
-- cimi_schermo.luau: the camera, the keys, what is seen). Third person, as in
-- Lisandra's own world: a run of three blows, the third upwards; the glove, which
-- fetches and throws; a dash. What comes out of the wall is half in one world and half
-- in the other, and only the scythe cuts that: it is thrown up to her, and she
-- reaps it into the wall. Cracked enough, the wall opens. Three times:
--
--   1  the wall drops pieces of itself, that hop after whoever is there: strike them
--      up into the air, and the longer they are kept there the more they are worth;
--   2  it pushes beams across the yard: strike the end of one up, and she cuts it;
--   3  her scythe is planted in the crack, and she hangs from it: throw her the
--      pieces with the glove, and she drives it in with them.
--
-- She does not stand and wait. By herself she goes after the pieces on the ground and reaps
-- them up, sends the scythe round the yard, puts herself before whoever is about to be
-- leapt on, and when she hangs from the scythe calls up the dead, who hold the pieces fast.
-- What she does alone is worth a third of what is done with her.
--
-- Bare, the core takes the pieces; and she kneels in the nave behind her planted scythe and calls. What is left of the wall goes
-- for her, so it is kept off her: each piece broken gives her voice, each that gets to her takes some. Heard, the dead get up,
-- out of graves, chapel and crypt, and throw themselves at the core: a whole act of it, and some of the next. And then they
-- are let go. The wasteland is the wall's other side (parete.luau).
local L = require("./layout")
local M = require("./mondi")
local P = require("./cimi_pianta")
local R = require("./parete")
local F = require("./faces")
local W = {}
local I, G = P.I, L.G
local X = M.LIST[I].x
W.I = I
W.PER = 4
W.busy = true
W.still = true                              -- no echo: the pieces are fought by hand
W.longer = 8
W.spares = { laboratorio = true, cimitero = true } :: { [string]: boolean }
local NEED = 100
local SPEED, FALLS = 4.4, -17.0

core.register_mob("soglia:lisandra", core.register_model("soglia:lisandra", "lisandra.gltf"), 1000, 3.0, "worker", 0, 1, 1, "", 1, 0, true, 0, false, "soglia:never")
F.setup("lisandra")
core.register_item("soglia:falce", 1)
core.item_counts_as("soglia:falce", "weapon")
core.register_model("soglia:falce_held", "falce_held.gltf")
for _, body in { "human", "woman", "mole", "frog", "fox", "lizard" } do
    core.register_model(`soglia:guanto_{body}`, `guanto_{body}.gltf`)
    core.register_model(`soglia:guanto_{body}_arms`, `guanto_{body}_arms.gltf`)
end
core.register_model("soglia:guanto_arms", "guanto_arms.gltf")
local GLOVE = core.register_model("soglia:guanto", "guanto.gltf")
local WORN = 7
for _, n in { "cero", "mano_aperta", "mano_chiusa", "gargoyle", "sposa_pietra", "campana", "bara", "scheletro", "scudiero", "spettro", "risorti" } do core.register_model("soglia:" .. n, n .. ".gltf") end

type Battle = {
    there: (i: number) -> { number }, tells: (i: number, text: string) -> (), sound: (i: number, name: string) -> (),
    hurts: (p: number, n: number) -> (), bares: (i: number) -> (), points: (i: number) -> number, count: () -> number, open: (i: number) -> boolean,
    core: (i: number, n: number) -> (), bare: (i: number) -> boolean, holds: (i: number, secs: number) -> (), waits: (i: number, secs: number) -> (),
}
-- does: "cade" out of the wall, "va", "carica", "balza", "stordito", "aria", "sospeso" (she is there), "preso", "lanciato".
type Piece = {
    id: number, x: number, y: number, z: number, vx: number, vy: number, vz: number, does: string, t: number, air: number, by: number,
    ax: number, ay: number, az: number, bx: number, by_: number, bz: number, long: number, to: string, ready: number,
}
type Fighter = { combo: number, since: number, cool: number, held: number, leave: number, safe: number, dash: number, glove: boolean, kept: number }
type Beam = { x: number, tip: number, at: number, over: number, hits: number, out: boolean, cells: { { number } }, up: number }
local B: Battle
local T = 0.0
local phase, was, empty = "", 1, 0.0
local cracks = 0.0
local pieces: { Piece } = {}
local serial = 0
local next_piece, next_beam = 0.0, 0.0
local beam: Beam? = nil
local fighters: { [number]: Fighter } = {}
local lisa, face = 0, nil :: F.Face?
local her = { x = 0.0, y = 0.0, z = 0.0, does = "", t = 0.0, prey = 0, ready = 0.0, fx = 0.0, fy = 0.0, fz = 0.0, clip = "" }
local said: { { t: number, text: string } } = {}
local spoken = 0.0
local after: { { t: number, run: () -> () } } = {}
local told_weak = false
local T_STEP = 0.05                         -- how long this tick was
local home = { x = P.LISA[1], z = P.LISA[2] }  -- where she comes down: wherever she last was needed
local guard, throws, calls, alone = 0.0, 0.0, 0.0, 0  -- when she may again; alone: a piece she has put up herself
-- She calls the dead: "" | "va" | "chiama" | "sorgono" | "congedo"; since when, how much of it is done, struck when, held open till.
local call = { stage = "", t = 0.0, got = 0.0, hit = -9.0, held = 0.0, from = 0.0, told = 0.0 }
local prize = false                         -- they have cracked the wall as well
type Scythe = { x: number, z: number, dx: number, dz: number, t: number, long: number, got: { [number]: boolean } }
local scythe: Scythe? = nil

function W.mine(id: number): boolean return core.mob_kind(id) == "soglia:lisandra" end
local function round(): number return math.clamp(B.points(I) // W.PER + 1, 1, 3) end
function W.need(): number return NEED end
function W.cracked(): number return cracks end
local function sends()
    B.tells(I, string.format("cimi\t%s\t%d\t%.1f", phase, round(), R.till(I)))
end
local function says(wait: number, text: string)
    spoken = math.max(T, spoken) + wait
    table.insert(said, { t = spoken, text = text })
    spoken += 3.2
end
local function hush() said, spoken = {}, 0 end
local function later(secs: number, run: () -> ()) table.insert(after, { t = T + secs, run = run }) end
local function sound(name: string, x: number, y: number, z: number) core.play_sound("soglia:" .. name, X + x, y, z) end
local function of(p: number): Fighter
    local q = fighters[p]
    if q == nil then
        q = { combo = 0, since = -9, cool = 0, held = 0, leave = 0, safe = 0, dash = 0, glove = false, kept = 0 }
        fighters[p] = q
    end
    return q
end
local function piece(id: number): Piece?
    for _, o in pieces do if o.id == id then return o end end
    return nil
end
local function drops(o: Piece)
    for _, q in fighters do if q.held == o.id then q.held = 0 end end
    if her.prey == o.id then her.prey = 0 end
end
local function breaks(k: number)
    local o = pieces[k]
    table.remove(pieces, k)
    drops(o)
    B.tells(I, string.format("cimi_rotto\t%d\t%.1f\t%.1f\t%.1f", o.id, X + o.x, o.y, o.z))
end

-- ------------------------------------------------ the wall
local function opens()
    if phase ~= "lotta" then return end
    cracks = NEED
    sends()
    B.bares(I)
end
local function cracked(n: number, mine: boolean?)
    if phase ~= "lotta" then return end
    if mine then
        n *= R.takes(I, T)
        R.opens(I, T)
    end
    cracks = math.min(NEED, cracks + n)
    sends()
    if cracks >= NEED then later(0.5, opens) end
end
function W.cracks(n: number) cracked(n * 0.2) end
-- A piece has got to where it was sent.
local function arrives(k: number)
    local o = pieces[k]
    local to = o.to
    B.tells(I, string.format("cimi_botto\t%.1f\t%.1f\t%.1f\t%d", X + o.x, o.y, o.z, if to == "cuore" then 2 else 1))
    B.sound(I, "botto")
    local air = o.air
    breaks(k)
    if to == "cuore" then
        if B.bare(I) then B.core(I, if air > 0 then 2 else 1) end
    elseif to == "falce" then
        core.mob_act(lisa, "batte", "soglia:falce")
        her.clip = ""
        B.sound(I, "falce")
        cracked(25, true)
        if cracks < NEED and math.random() < 0.5 then says(0, "È entrata di un palmo. Un altro.") end
    elseif to == "parete" then cracked(6, true)
    else cracked((if round() == 2 then 9 else math.min(34, 20 + 5 * air)) * (if o.id == alone then 0.35 else 1), true) end
end
local function sent(o: Piece, to: string, long: number)
    drops(o)
    o.does, o.t, o.to, o.long = "lanciato", T, to, long
    o.ax, o.ay, o.az = o.x, o.y, o.z
    if to == "cuore" then
        o.bx, o.by_, o.bz = 0.5, G + 1 + M.LIST[I].y + 19.5, M.LIST[I].z
    elseif to == "falce" then o.bx, o.by_, o.bz = P.SEAM[1], G + P.SEAM[2] + 1.6, P.SEAM[3] + 1
    else o.bx, o.by_, o.bz = math.clamp(o.x, -16, 16), G + 9 + math.random() * 12, P.WALL + 0.6 end
end
local function calling(): boolean return call.stage == "va" or call.stage == "chiama" end
local function falls_out(near: number)
    local x, _, z = core.player_pos(near)
    if x == nil then return end
    if calling() then x, z = X + P.CALL[1], P.CALL[2] end
    local a = math.random() * 2 * math.pi
    local tx, tz = math.clamp(x - X + math.cos(a) * 7, -11, 11), math.clamp(z + math.sin(a) * 7, -20, 15)
    serial += 1
    local sx = math.clamp(tx + (math.random() - 0.5) * 16, -16, 16)
    local o: Piece = { id = serial, x = sx, y = G + 13, z = P.WALL + 1, vx = 0, vy = 0, vz = 0, does = "cade", t = T, air = 0, by = 0,
        ax = sx, ay = G + 11 + math.random() * 9, az = P.WALL + 1, bx = tx, by_ = G + 1 + P.R, bz = tz, long = if phase == "aperto" then 1.1 else 1.5, to = "", ready = 0 }
    table.insert(pieces, o)
    B.tells(I, string.format("cimi_cade\t%.1f\t%.1f\t%.2f\t%.2f", X + tx, tz, T, T + o.long))
end

-- ------------------------------------------------ the beams
local function soft(b: Beam)
    for _, c in b.cells do core.set_block(c[1], c[2], c[3], 0) end
    b.cells = {}
end
local function pushes(list: { number })
    local x, _, z = core.player_pos(list[math.random(#list)])
    if x == nil then return end
    local bx = math.clamp(math.floor(x - X), -6, 5) + 0.5
    beam = { x = bx, tip = math.clamp(math.floor(z) + 4, -10, 14), at = T + P.WARN, over = T + P.WARN + P.STAYS, hits = 0, out = false, cells = {}, up = 0 }
    local b = beam :: Beam
    B.tells(I, string.format("cimi_trave\t%.1f\t%.1f\t%.2f\t%.2f", X + b.x, b.tip, b.at, b.over))
    B.sound(I, "avviso")
end
local function comes_out(b: Beam)
    b.out = true
    B.sound(I, "botto")
    for _, p in B.there(I) do
        local x, y, z = core.player_pos(p)
        if x == nil then continue end
        local dx = x - X - b.x
        if math.abs(dx) > P.HALF + 1.0 or z > b.tip + 1.2 or y > G + 1 + P.HIGH then continue end
        core.player_place(p, X + b.x + (if dx >= 0 then 1 else -1) * (P.HALF + 1.7), G + 1.1, z)
        core.player_launch(p, (if dx >= 0 then 1 else -1) * 9, 5, 4, 0.8)
        if T > of(p).safe then B.hurts(p, 5) end
    end
    local skin, seam = { core.node_id("soglia:pelle"), core.node_id("soglia:pelle_b") }, core.node_id("soglia:vena")
    local fx = math.floor(X + b.x)
    for z = P.EDGE, b.tip do for dx = -P.HALF, P.HALF do for h = 1, P.HIGH do
        if core.get_block(fx + dx, G + h, z) ~= 0 then continue end
        core.set_block(fx + dx, G + h, z, if z > b.tip - 2 and dx == 0 then seam elseif z % 4 == 0 then skin[2] else skin[1])
        table.insert(b.cells, { fx + dx, G + h, z })
    end end end
end
local function beam_hit(n: number, x: number, z: number): boolean
    local b = beam
    if b == nil or not b.out or b.up > 0 then return false end
    if math.abs(x - b.x) > P.HALF + 3.4 or math.abs(z - b.tip) > 4.6 then return false end
    b.hits += n
    B.tells(I, string.format("cimi_urto\t%.1f\t%.1f\t%.1f", X + b.x, G + 2.4, b.tip + 0.6))
    if b.hits >= 5 and round() == 2 then
        soft(b)
        b.up, b.over = T, T + 9
        B.tells(I, string.format("cimi_alza\t%.2f", T))
        her.ready = 0
    end
    return true
end

-- ------------------------------------------------ Lisandra
local function acts(clip: string, held: string?)
    if her.clip == clip then return end
    her.clip = clip
    core.mob_act(lisa, clip, held or "soglia:falce")
end
local function stands(): (number, number, number)
    if round() == 3 and phase == "lotta" then return P.SEAM[1], G + P.SEAM[2], P.SEAM[3] + 0.9 end
    return home.x, G + 1, home.z
end
-- Down where she is, if there is flat ground there.
local function settles(ax: number, az: number)
    local x: number, z: number = math.clamp(ax, -13, 13), math.clamp(az, -20, 14)
    local _, hy = core.raycast(X + x, G + 6, z, 0, -1, 0, 12)
    if hy and hy < G + 0.9 then home.x, home.z = x, z end
end
local ways: (number) -> boolean
local function goes(does: string)
    her.does, her.t, her.fx, her.fy, her.fz = does, T, her.x, her.y, her.z
end
-- ------------------------------------------------ the dead
local function stage(name: string)
    call.stage, call.t = name, T
end
-- Whatever ends the act ends this too: they come off it, and are let go.
local function rest()
    stage("congedo")
    B.tells(I, string.format("cimi_riposo\t%.2f", T))
    B.sound(I, "campana")
end
local function rise()
    stage("sorgono")
    call.got = 0
    B.holds(I, P.BLOWS[#P.BLOWS] + 3)
    B.waits(I, P.BLOWS[#P.BLOWS] + 6)
    B.tells(I, string.format("cimi_risorti\t%.2f", T))
    B.sound(I, "sposa_invoca")
    W.late = 3.6
    next_piece = T + P.BLOWS[#P.BLOWS] + 4
    -- What was about is let go of its shape.
    for k = #pieces, 1, -1 do breaks(k) end
    hush()
    says(0.2, "Voi che dormite qui: in piedi. Un'ultima volta.")
    says(0.4, "Là. Tutti.")
    for k, at in P.BLOWS do
        later(at, function()
            if call.stage ~= "sorgono" then return end
            B.sound(I, "botto")
            if k > 1 then B.sound(I, "zombie_say") end
            B.core(I, 1)
        end)
    end
end
local function struck()
    call.got, call.hit = math.max(0, call.got - P.LESS), T
    sound("ferita", her.x, her.y + 1, her.z)
    B.tells(I, string.format("cimi_urto\t%.1f\t%.1f\t%.1f", X + her.x, her.y + 1, her.z))
    if #said == 0 and T > call.told then
        call.told = T + 9
        says(0, "Mi distraggono. Teneteli lontani!")
    end
end
-- What she does while she is at it.
local function voices(dt: number)
    local k = T - call.t
    core.mob_face(lisa, X + P.CALL[1], P.HEART)
    if call.stage == "va" then
        if k < dt * 1.5 then goes("voce") end
        local u = math.clamp(k / 0.7, 0, 1)
        her.x, her.y, her.z = her.fx + (P.CALL[1] - her.fx) * u, her.fy + (G + 1 - her.fy) * u + math.sin(u * math.pi) * 2.4, her.fz + (P.CALL[2] - her.fz) * u
        acts("incede")
        if u >= 1 then
            stage("chiama")
            acts("evoca_pianta")
        end
    elseif call.stage == "chiama" then
        if k > 0.56 and k < 0.56 + dt * 1.5 then
            sound("spada_forte", her.x, her.y, her.z)
            B.tells(I, string.format("cimi_mieti\t%.1f\t%.1f\t%.1f", X + her.x, G + 1.2, her.z))
        end
        if k > 0.98 then
            acts(if T - call.hit < 0.58 then "evoca_scossa" else "evoca_prega", "")
            if T - call.hit > 0.58 then call.got += dt end
        end
        -- It stays open for her, but not for ever.
        if T > call.held and T - call.from < 24 then
            call.held = T + 3
            B.holds(I, 6)
        end
        if call.got >= P.VOICE then rise() end
    elseif call.stage == "sorgono" then acts(if k < 1.58 then "evoca_chiama" else "evoca_guida", "")
    else
        acts("evoca_congeda", "")
        if k > 2.95 then
            call.stage = ""
            settles(her.x, her.z)
            her.does, her.ready = "", T + 0.4
        end
    end
    core.mob_place(lisa, X + her.x, her.y, her.z)
end
local LEAP, CUT, BACK = 0.42, 0.34, 0.6
local function lisandra()
    if call.stage ~= "" then
        voices(T_STEP)
        return
    end
    local sx, sy, sz = stands()
    local k = T - her.t
    if her.does == "" then
        local d = math.abs(her.x - sx) + math.abs(her.y - sy) + math.abs(her.z - sz)
        if d > 0.5 then
            settles(her.x, her.z)
            goes("torna")
            return
        end
        acts(if round() == 3 and phase == "lotta" then "appesa" elseif phase == "fine" then "calma" else "attesa")
        if T < her.ready then return end
        local b = beam
        if b and b.up > 0 and T > b.up + 0.35 then
            her.prey = -1
            goes("salta")
            acts("miete_carica")
            return
        end
        if round() == 3 and phase == "lotta" then
            if T > calls and #pieces > 0 then
                -- The dead have her by name: every piece on the ground is held.
                calls = T + 15
                acts("invoca")
                her.ready = T + 2.4
                sound("campana", her.x, her.y, her.z)
                local text = "cimi_anime"
                for _, o in pieces do
                    if o.does ~= "va" and o.does ~= "carica" and o.does ~= "balza" and o.does ~= "stordito" then continue end
                    drops(o)
                    o.does, o.t, o.vx, o.vz = "stordito", T + 3.2, 0, 0
                    text ..= string.format("\t%.1f\t%.1f", X + o.x, o.z)
                end
                B.tells(I, text)
                if #said == 0 then says(0, "Voi che dormite qui: teneteli fermi!") end
            end
            return
        end
        for _, o in pieces do
            if o.does == "aria" and o.y > G + 3.6 and o.vy < 7 then
                her.prey = o.id
                goes("salta")
                acts("miete_carica")
                return
            end
        end
        ways(k)
    elseif her.does == "corre" or her.does == "para" or her.does == "spazza" or her.does == "lancia" then
        if not ways(k) then goes("torna") end
    elseif her.does == "salta" then
        local tx, ty, tz
        local o = if her.prey > 0 then piece(her.prey) else nil
        local b = beam
        if o then
            tx, ty, tz = o.x + 1.4, o.y - 0.8, o.z + 1.2
            if k > LEAP * 0.6 then o.does = "sospeso" end
        elseif her.prey == -1 and b then tx, ty, tz = b.x + 1.5, G + 7, b.tip - 7
        else goes("torna") return end
        local u = math.clamp(k / LEAP, 0, 1)
        her.x, her.y, her.z = her.fx + (tx - her.fx) * u, her.fy + (ty - her.fy) * u + math.sin(u * math.pi) * 1.2, her.fz + (tz - her.fz) * u
        core.mob_face(lisa, X + tx - 1.4, tz - 3)
        if u >= 1 then
            goes("taglia")
            acts("miete")
            sound("falce", her.x, her.y, her.z)
            B.tells(I, string.format("cimi_falce\t%.1f\t%.1f\t%.1f", X + tx - 1.4, ty + 0.8, tz - 1.2))
            if o then
                o.air += 1
                sent(o, if B.bare(I) then "cuore" else "muro", 0.55)
            elseif b then
                B.sound(I, "botto")
                cracked(34, true)
                B.tells(I, "cimi_tagliata")
                beam = nil
                next_beam = T + 4
                hush()
                says(0.2, if cracks < 60 then "Tagliata. Di là se ne accorgono, credo." else "Ancora una, e cede.")
            end
        end
    elseif her.does == "taglia" then
        if k > CUT then
            settles(her.x, her.z)
            goes("torna")
            acts("incede")
        end
    else
        local u = math.clamp(k / BACK, 0, 1)
        local high = math.sin(u * math.pi) * 2
        her.x, her.y, her.z = her.fx + (sx - her.fx) * u, her.fy + (sy - her.fy) * u + high, her.fz + (sz - her.fz) * u
        if u >= 1 then
            her.does, her.ready = "", T + 0.7
            if round() == 3 and phase == "lotta" then core.mob_face(lisa, X + her.x, 60) end
        end
    end
    core.mob_place(lisa, X + her.x, her.y, her.z)
end

local function knocks(o: Piece, dx: number, dz: number, n: number)
    drops(o)
    o.does, o.t, o.vx, o.vz = "stordito", T, dx * n, dz * n
end
-- What she does of her own: starts it, from standing (does is ""), or goes on with it; false when it is over.
ways = function(k: number): boolean
    local function faces(x: number, z: number) core.mob_face(lisa, X + x, z) end
    if her.does == "" then
        if phase ~= "lotta" and phase ~= "aperto" then return false end
        -- One of them is on its way up: that first.
        for _, o in pieces do if o.does == "aria" and o.vy > 0 then return false end end
        -- Somebody is about to be leapt on, near enough: before them.
        if T > guard then
            for _, o in pieces do
                if o.does ~= "carica" or T - o.t > 0.5 then continue end
                if (o.x - her.x) ^ 2 + (o.z - her.z) ^ 2 > 15 * 15 then continue end
                guard = T + 5
                her.prey = o.id
                goes("para")
                acts("para")
                return true
            end
        end
        -- The scythe, round the yard: when there is a row of them.
        if T > throws and #pieces >= 2 then
            for _, o in pieces do
                local dx, dz = o.x - her.x, o.z - her.z
                local d = math.sqrt(dx * dx + dz * dz)
                if (o.does ~= "va" and o.does ~= "stordito") or d < 5 or d > 17 then continue end
                throws = T + 11
                scythe = { x = her.x, z = her.z, dx = dx / d, dz = dz / d, t = T + 0.45, long = math.min(18, d + 5), got = {} }
                goes("lancia")
                acts("lancia")
                faces(o.x, o.z)
                B.tells(I, string.format("cimi_lancio\t%.1f\t%.1f\t%.3f\t%.3f\t%.2f\t%.1f", X + her.x, her.z, dx / d, dz / d, T + 0.45, d + 5))
                return true
            end
        end
        -- Or the nearest on the ground, that nobody is at.
        local best, near = nil :: Piece?, 20.0
        for _, o in pieces do
            if (o.does ~= "va" or T - o.t < 0.4) and o.does ~= "stordito" then continue end
            local d = math.sqrt((o.x - her.x) ^ 2 + (o.z - her.z) ^ 2)
            if d < near then best, near = o, d end
        end
        if best then
            her.prey = best.id
            goes("corre")
            acts("run")
            return true
        end
        return false
    end
    local o = if her.prey > 0 then piece(her.prey) else nil
    if her.does == "lancia" then
        if k > 0.5 then acts("vuota") end
        return scythe ~= nil and k < 3
    end
    if o == nil or o.does == "lanciato" or o.does == "sospeso" or o.does == "preso" or o.does == "aria" and her.does == "corre" then return false end
    local dx, dz = o.x - her.x, o.z - her.z
    local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
    if her.does == "corre" then
        if k > 4 then return false end
        faces(o.x, o.z)
        if d > 2.6 then
            local step = math.min(d - 2.4, 7.5 * T_STEP)
            her.x, her.z = her.x + dx / d * step, her.z + dz / d * step
            return true
        end
        goes("spazza")
        acts("miete")
        return true
    elseif her.does == "spazza" then
        if k < 0.3 then return true end
        if her.fy > 0 then
            -- From below: up it goes, and her next leap is after it.
            her.fy = -1
            sound("falce", her.x, her.y, her.z)
            B.tells(I, string.format("cimi_mieti\t%.1f\t%.1f\t%.1f", X + her.x, her.y + 1.1, her.z))
            drops(o)
            o.does, o.t, o.vx, o.vy, o.vz, o.air, o.by = "aria", T, dx / d * 0.6, 13, dz / d * 0.6, 0, 0
            alone = o.id
        end
        if k > 0.62 then
            settles(her.x, her.z)
            her.does, her.ready = "", T
            return true
        end
        return true
    end
    -- "para": between it and who it was after, and it is thrown back.
    faces(o.x, o.z)
    if k < 0.35 then
        local tx, tz = o.x + o.vx * 2.4, o.z + o.vz * 2.4
        local u = math.min(1, k / 0.3)
        her.x, her.z = her.fx + (tx - her.fx) * u, her.fz + (tz - her.fz) * u
        her.y = her.fy + math.sin(u * math.pi) * 0.8
        return true
    end
    if o.does == "carica" or o.does == "balza" then
        sound("spada_forte", her.x, her.y, her.z)
        B.tells(I, string.format("cimi_urto\t%.1f\t%.1f\t%.1f", X + o.x, o.y, o.z))
        knocks(o, -o.vx, -o.vz, 9)
        if #said == 0 and math.random() < 0.4 then says(0, "Dietro di me.") end
    end
    if k > 0.8 then
        settles(her.x, her.z)
        her.does, her.ready = "", T + 0.2
    end
    return true
end
-- Her scythe, out and back: what it passes goes up.
local function flies()
    local s = scythe
    if s == nil or T < s.t then return end
    local u = (T - s.t) / 1.5
    if u >= 1 or lisa == 0 then
        scythe = nil
        if her.does == "lancia" then
            her.does, her.ready = "", T + 0.3
            acts("riprende")
        end
        return
    end
    local far = math.sin(u * math.pi) * s.long
    local x, z = s.x + s.dx * far, s.z + s.dz * far
    for _, o in pieces do
        if s.got[o.id] or (o.does ~= "va" and o.does ~= "carica" and o.does ~= "balza" and o.does ~= "stordito") then continue end
        if (o.x - x) ^ 2 + (o.z - z) ^ 2 > 7 then continue end
        s.got[o.id] = true
        drops(o)
        o.does, o.t, o.vx, o.vy, o.vz, o.air = "aria", T, 0, 11, 0, 0
        sound("ferita", o.x, o.y, o.z)
        B.tells(I, string.format("cimi_urto\t%.1f\t%.1f\t%.1f", X + o.x, o.y, o.z))
    end
end

-- ------------------------------------------------ the players' blows
local function plays(p: number, q: Fighter, clip: string, secs: number, dx: number, dz: number)
    q.leave = T + secs
    core.player_clip(p, clip, dx, dz)
end
-- What a blow is struck with: any weapon and any tool, whichever mod it is of, and nothing else. It is the
-- engine that knows which they are (core.item_kind: what it digs, what it strikes for, whether it wears out, or
-- what its mod said with core.item_counts_as), so there is no list of names here to keep.
local warned: { [number]: number } = {}
local function armed(p: number): boolean
    local held = core.held_item(p)
    local kind = if held ~= "" then core.item_kind(core.item_id(held)) else ""
    if kind == "weapon" or kind == "tool" then return true end
    if T >= (warned[p] or 0) then
        warned[p] = T + 4
        core.notice(p, "Con questo non si combatte: impugna un'arma o un attrezzo.")
    end
    return false
end
local function strikes(p: number, dx: number, dz: number)
    local q = of(p)
    local x, y, z = core.player_pos(p)
    if x == nil or T < q.cool then return end
    if q.held == 0 and not armed(p) then
        q.combo, q.cool = 0, T + 0.3
        return
    end
    x -= X
    if q.held > 0 then return end
    local flies = core.raycast(X + x, y + 0.2, z, 0, -1, 0, 1.2) == nil
    if T - q.since > 1.0 then q.combo = 0 end
    -- The nearest about where they look: they turn to it.
    local best, near = nil :: Piece?, 5.2
    for _, o in pieces do
        if o.does == "lanciato" or o.does == "cade" or o.does == "sospeso" then continue end
        local ox, oz = o.x - x, o.z - z
        local d = math.max(0.1, math.sqrt(ox * ox + oz * oz))
        if d < near and math.abs(o.y - y - 1) < 3.6 and (ox * dx + oz * dz) / d > -0.2 then best, near = o, d end
    end
    if best and best.id == alone then alone = 0 end
    if best then dx, dz = (best.x - x) / math.max(near, 0.1), (best.z - z) / math.max(near, 0.1) end
    q.combo = q.combo % 3 + 1
    q.since = T
    local third = q.combo == 3
    q.cool = T + (if flies then 0.28 elseif third then 0.5 else 0.3)
    plays(p, q, if flies then (if q.combo % 2 == 0 then "duel_air2" else "duel_air1") elseif third then "duel_lift" elseif q.combo == 2 then "duel_cut2" else "duel_cut1", if third then 0.6 else 0.45, dx, dz)
    sound(if third then "spada_forte" else "spada", x, y + 1, z)
    B.tells(I, string.format("cimi_scia\t%.1f\t%.1f\t%.1f\t%.2f\t%.2f\t%d", X + x, y, z, dx, dz, if flies then 4 else q.combo))
    if flies then core.player_launch(p, dx * 4, 3.4, dz * 4, 0.4)
    elseif near > 1.9 then core.player_launch(p, dx * math.min(9, near * 3), 0, dz * math.min(9, near * 3), 0.22) end
    later(0.14, function()
        local px, py, pz = core.player_pos(p)
        if px == nil then return end
        px -= X
        local got = false
        local broken: { number } = {}
        for _, o in pieces do
            if o.does == "lanciato" or o.does == "cade" or o.does == "sospeso" or o.does == "preso" then continue end
            local ox, oz = o.x - px, o.z - pz
            local d = math.max(0.1, math.sqrt(ox * ox + oz * oz))
            if d > 3.9 or math.abs(o.y - py - 1) > 3.4 or (d > 1.4 and (ox * dx + oz * dz) / d < 0.1) then continue end
            got = true
            B.tells(I, string.format("cimi_urto\t%.1f\t%.1f\t%.1f", X + o.x, o.y, o.z))
            o.by = p
            if third and calling() then table.insert(broken, o.id)
            elseif o.does == "aria" then
                o.vy = math.max(o.vy, 6.5)
                o.vx, o.vz = 0, 0
                o.air += 1
            elseif third then
                drops(o)
                o.does, o.t, o.vx, o.vy, o.vz, o.air = "aria", T, dx * 0.8, 13.6, dz * 0.8, 0
            else knocks(o, dx, dz, 2.4) end
        end
        -- She has no hand free for them now: they go to pieces, and what was held in them goes to her.
        for _, id in broken do
            for k, o in pieces do
                if o.id ~= id then continue end
                B.tells(I, string.format("cimi_voce_piu\t%.1f\t%.1f\t%.1f", X + o.x, o.y, o.z))
                breaks(k)
                call.got += P.MORE
                break
            end
        end
        if beam_hit(if third then 2 else 1, px, pz) then got = true end
        if got then sound("ferita", px, py + 1, pz) end
    end)
end
-- The glove: what is there comes; what is held goes.
local function gloves(p: number, dx: number, dz: number)
    local q = of(p)
    local x, y, z = core.player_pos(p)
    if x == nil or T < q.cool then return end
    x -= X
    q.cool = T + 0.45
    local o = if q.held > 0 then piece(q.held) else nil
    if o and o.does == "preso" then
        if T < q.kept then return end
        plays(p, q, "duel_shove", 0.56, dx, dz)
        sound("lancio", x, y + 1, z)
        -- Where they look: her, the core, or the wall anywhere.
        local function toward(tx: number, tz: number): number
            local ax, az = tx - x, tz - z
            return (ax * dx + az * dz) / math.max(0.1, math.sqrt(ax * ax + az * az))
        end
        q.held = 0
        if B.bare(I) and toward(0.5, M.LIST[I].z) > 0.8 then sent(o, "cuore", 0.8)
        elseif phase == "lotta" and round() == 3 and toward(P.SEAM[1], P.SEAM[3]) > 0.82 then sent(o, "falce", 0.8)
        elseif toward(math.clamp(x, -16, 16), P.WALL) > 0.6 then sent(o, "parete", 0.8)
        else
            o.does, o.t, o.vx, o.vy, o.vz, o.air = "aria", T, dx * 9, 7, dz * 9, 0
        end
        B.tells(I, string.format("cimi_mano\t%.1f\t%.1f\t%.1f\t0\t%.2f\t%.2f", X + x, y, z, dx, dz))
        return
    end
    local best, score = nil :: Piece?, -9.0
    for _, c in pieces do
        if c.does == "lanciato" or c.does == "cade" or c.does == "sospeso" or c.does == "preso" then continue end
        local ox, oz = c.x - x, c.z - z
        local d = math.max(0.1, math.sqrt(ox * ox + oz * oz))
        local s = (ox * dx + oz * dz) / d
        if d < 16 and s > 0.35 and s * 6 - d * 0.4 > score then best, score = c, s * 6 - d * 0.4 end
    end
    plays(p, q, "duel_grab", 0.5, dx, dz)
    sound("guanto", x, y + 1, z)
    if best then
        drops(best)
        best.does, best.t, best.by, best.ax, best.ay, best.az = "preso", T, p, best.x, best.y, best.z
        q.held, q.kept = best.id, T + 0.4
        sound("guanto_presa", best.x, best.y, best.z)
    end
    B.tells(I, string.format("cimi_mano\t%.1f\t%.1f\t%.1f\t%d\t%.2f\t%.2f", X + x, y, z, if best then best.id else 0, dx, dz))
end
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    if w[1] ~= "cimi_colpo" and w[1] ~= "cimi_guanto" and w[1] ~= "cimi_scatto" then return end
    local p = ev.player :: number
    local px = core.player_pos(p)
    local dx, dz = tonumber(w[2]), tonumber(w[3])
    if B == nil or px == nil or M.where(px) ~= I or dx == nil or dz == nil or dx ~= dx or dz ~= dz then return end
    local l = math.sqrt(dx * dx + dz * dz)
    if l < 0.1 or l > 10 then return end
    dx, dz = dx / l, dz / l
    if w[1] == "cimi_colpo" then strikes(p, dx, dz)
    elseif w[1] == "cimi_guanto" then gloves(p, dx, dz)
    else
        local q = of(p)
        if T < q.dash then return end
        q.dash, q.safe = T + 0.9, T + 0.4
        plays(p, q, "duel_dash", 0.34, dx, dz)
        core.player_launch(p, dx * 15, 0.5, dz * 15, 0.28)
    end
end)

-- ------------------------------------------------ the pieces
local function floor(x: number, y: number, z: number): number?
    local _, hy = core.raycast(X + x, y + 0.5, z, 0, -1, 0, 30)
    return if hy then hy + 1 else nil
end
local function moves(list: { number }, dt: number)
    local busy = 0
    for _, o in pieces do if o.does == "carica" or o.does == "balza" then busy += 1 end end
    for k = #pieces, 1, -1 do
        local o = pieces[k]
        local age = T - o.t
        if o.does == "cade" or o.does == "lanciato" then
            local u = math.clamp(age / o.long, 0, 1)
            local high = if o.does == "cade" then 6 else 2
            if o.does == "cade" then u = u ^ 1.6 end
            o.x, o.y, o.z = o.ax + (o.bx - o.ax) * u, o.ay + (o.by_ - o.ay) * u + math.sin(u * math.pi) * high, o.az + (o.bz - o.az) * u
            if u < 1 then continue end
            if o.does == "lanciato" then arrives(k) continue end
            o.does, o.t, o.ready = "va", T, T + 1.2
            sound("botto", o.x, o.y, o.z)
            for _, p in list do
                local x, y, z = core.player_pos(p)
                if x and (x - X - o.x) ^ 2 + (z - o.z) ^ 2 < 5 and y < G + 4 and T > of(p).safe then
                    B.hurts(p, 4)
                    core.player_launch(p, (x - X - o.x) * 4, 5, (z - o.z) * 4, 0.6)
                end
            end
            continue
        end
        if o.does == "preso" then
            local x, y, z = core.player_pos(o.by)
            local q = fighters[o.by]
            if x == nil or q == nil or q.held ~= o.id or age > 6 then
                if q and q.held == o.id then q.held = 0 end
                knocks(o, 0, 0, 0)
                continue
            end
            local u = math.clamp(age / 0.35, 0, 1)
            o.x, o.y, o.z = o.ax + (x - X - o.ax) * u, o.ay + (y + 3.1 - o.ay) * u, o.az + (z - o.az) * u
            continue
        end
        if o.does == "sospeso" then
            if age > 9 or her.prey ~= o.id then o.does = "aria" end
            continue
        end
        if o.does == "aria" then
            o.vy += FALLS * dt
            o.x, o.y, o.z = o.x + o.vx * dt, o.y + o.vy * dt, o.z + o.vz * dt
        elseif o.does == "stordito" then
            o.x, o.z = o.x + o.vx * dt, o.z + o.vz * dt
            o.vx, o.vz = o.vx * 0.86, o.vz * 0.86
            if age > 0.9 then o.does, o.t = "va", T end
        end
        local low = floor(o.x, o.y, o.z)
        if low == nil or low < G - 3 then
            -- Over the edge, or on nothing.
            if o.y < G - 8 then breaks(k) continue end
            if o.does ~= "aria" then o.does, o.vx, o.vy, o.vz = "aria", 0, 0, 0 end
        elseif o.does == "aria" then
            if o.vy < 0 and o.y <= low + P.R then
                o.y = low + P.R
                o.does, o.t, o.vx, o.vz = "stordito", T, 0, 0
                sound("botto", o.x, o.y, o.z)
            end
            continue
        else o.y += (low + P.R - o.y) * 0.4 end
        if o.does == "stordito" or o.does == "aria" then continue end
        local best, who = 1e9, 0
        local tx, ty, tz = 0.0, 0.0, 0.0
        for _, p in list do
            local x, y, z = core.player_pos(p)
            if x == nil then continue end
            local d = (x - X - o.x) ^ 2 + (z - o.z) ^ 2
            if d < best then best, who, tx, ty, tz = d, p, x - X, y, z end
        end
        -- While she calls, most of them are for her.
        if calling() and o.id % 4 ~= 0 then who, tx, ty, tz, best = -1, her.x, her.y, her.z, (her.x - o.x) ^ 2 + (her.z - o.z) ^ 2 end
        if who == 0 then continue end
        best = math.sqrt(best)
        local dx, dz = (tx - o.x) / math.max(best, 0.1), (tz - o.z) / math.max(best, 0.1)
        if o.does == "va" then
            if best > 3.1 then
                o.x, o.z = o.x + dx * SPEED * dt, o.z + dz * SPEED * dt
                for _, c in pieces do
                    if c ~= o and (c.x - o.x) ^ 2 + (c.z - o.z) ^ 2 < 5 then o.x, o.z = o.x + (o.x - c.x) * dt, o.z + (o.z - c.z) * dt end
                end
            elseif T > o.ready and busy < 2 then
                busy += 1
                o.does, o.t, o.vx, o.vz = "carica", T, dx, dz
                sound("avviso", o.x, o.y, o.z)
            end
        elseif o.does == "carica" then
            if age < 0.45 then o.vx, o.vz = dx, dz end
            if age > 0.75 then o.does, o.t, o.air = "balza", T, 0 end
        elseif o.does == "balza" then
            o.x, o.z = o.x + o.vx * 11 * dt, o.z + o.vz * 11 * dt
            if o.air == 0 and best < 2.1 and math.abs(ty - G - 1) < 2.2 then
                o.air = 1
                if who < 0 then struck()
                elseif T > of(who).safe then
                    core.player_launch(who, o.vx * 8, 4, o.vz * 8, 0.5)
                    core.player_clip(who, "duel_hurt")
                    of(who).leave = T + 0.4
                    B.hurts(who, 3)
                end
            end
            if age > 0.4 then o.does, o.t, o.air, o.ready = "va", T, 0, T + 1.5 + math.random() end
        end
    end
end

-- ------------------------------------------------ how it goes
local function clears()
    for _, b in { beam } do soft(b :: Beam) end
    beam = nil
    if lisa > 0 then core.mob_remove(lisa) end
    lisa, face = 0, nil
    for p, q in fighters do if q.glove then core.player_wear(p, WORN, 0) end end
    pieces, after, fighters, scythe = {}, {}, {}, nil
    call.stage, call.got, prize = "", 0, false
    home.x, home.z = P.LISA[1], P.LISA[2]
    hush()
    if B then B.tells(I, "conci") end
end
local function comes(): boolean
    lisa = core.spawn_mob("soglia:lisandra", X + P.LISA[1], G + 1.05, P.LISA[2])
    if lisa == 0 then return false end
    core.mob_undying(lisa, true)
    face = F.new(lisa, "lisandra")
    her = { x = P.LISA[1], y = G + 1, z = P.LISA[2], does = "", t = T, prey = 0, ready = 0, fx = 0, fy = 0, fz = 0, clip = "" }
    return true
end
local function begins(first: boolean)
    cracks, phase = 0, "lotta"
    W.late = 0
    if prize then
        prize = false
        cracks = if round() == 2 then 34 else 50
    end
    next_piece, next_beam = T + 2, T + (if round() == 3 then 9 else 4)
    sends()
    if not first then return end
    local r = round()
    if r == 1 then
        says(0.8, "È fermo a metà fra due mondi: solo la falce lo taglia. Voi lanciate, io mieto.")
        says(0, "Due colpi, e il terzo verso l'alto. Più resta in aria, meglio taglio.")
        says(5, "C'è qualcuno dietro questo muro. Corre. Corre sempre.")
    elseif r == 2 then
        says(0.8, "Adesso spinge le travi. Scansatele, poi colpite la punta: la alzate, e io taglio.")
        says(0, "Quello che togliamo di qua, si apre di là.")
    else
        says(0.8, "La falce è piantata nella crepa, e io con lei. Lanciatemi i pezzi col guanto!")
        says(0, "Uno alla volta. Come i chiodi di una bara.")
    end
end
function W.opened()
    if beam then
        soft(beam :: Beam)
        beam = nil
        B.tells(I, "cimi_tagliata")
    end
    phase = "aperto"
    hush()
    says(0.3, "È aperto. Teneteli lontani da me: devo svegliare qualcuno.")
    scythe = nil
    B.waits(I, 9)
    stage("va")
    call.hit, call.held, call.from, her.prey = -9, 0, T, 0
    next_piece = T + 1.5
    sends()
end
function W.hidden()
    local r = round()
    if call.stage == "sorgono" then
        prize = true
        hush()
        says(0.6, "Grazie. Adesso dormite davvero.")
        rest()
    elseif calling() then
        -- Not this time; but some of it stays.
        call.stage, call.got = "", call.got * 0.5
        her.does = ""
        says(0, "Qualcuno si è già girato. La prossima volta si alzano.")
    elseif r == was then says(0, "Si è richiuso. Ho tutto il tempo del mondo: si ricomincia.") end
    begins(r ~= was)
    was = r
end
function W.closed()
    phase = "fine"
    after = {}
    if beam then soft(beam :: Beam) end
    beam = nil
    for k = #pieces, 1, -1 do breaks(k) end
    hush()
    local long = 4.6
    if call.stage == "sorgono" then
        rest()
        says(0.4, "Grazie. Adesso dormite davvero.")
        long = 9.0
    elseif calling() then call.stage = "" end
    says(1.0, "Ha ceduto. E di là, per un momento, ho visto una mano.")
    sends()
    later(long, clears)
end
function W.resets()
    if B == nil then return end
    clears()
    phase, was, empty = "", 1, 0
end
function W.lure(): (number?, number?) return nil, nil end
function W.caught() end
W.title = "schegge"
function W.blow(list: { number }, hard: number, mark: (kind: string, delay: number, x: number, z: number, r: number, hurt: number, high: number) -> ())
    for _, p in list do
        local x, _, z = core.player_pos(p)
        if x == nil then continue end
        for n = 0, 1 + hard // 2 do
            local a = math.random() * 2 * math.pi
            mark("scheggia", 1.6 + n * 0.4, x + math.cos(a) * n * 6, z + math.sin(a) * n * 6, 2.8, 3, 0)
        end
    end
end

local sweep, posts = 0.0, 0.0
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
    for p, q in fighters do
        if q.leave > 0 and (T > q.leave or not here[p]) then
            q.leave = 0
            core.player_clip(p, "")
        end
        if not here[p] then
            if q.glove then core.player_wear(p, WORN, 0) end
            fighters[p] = nil
        end
    end
    local s = said[1]
    if s and T >= s.t then
        table.remove(said, 1)
        if face then F.talk(face, 50) end
        B.tells(I, `dice\tLisandra: «{s.text}»`)
    end
    if face then F.tick({ face }) end
    if phase == "fine" then
        if lisa > 0 then lisandra() end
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
    if lisa == 0 or core.mob_pos(lisa) == nil then
        clears()
        if not comes() then return end
        was = round()
        if phase ~= "aperto" then begins(true) end
    end
    for _, p in list do
        local q = of(p)
        if not q.glove then
            q.glove = true
            core.player_wear(p, WORN, GLOVE)
        end
    end
    local r = round()
    local most = if calling() then 3 elseif phase == "aperto" then 4 elseif r == 2 then 2 else math.min(5, 2 + #list)
    if T > next_piece and #pieces < most then
        next_piece = T + (if phase == "aperto" then 1.4 elseif r == 3 then 2.4 else 3.2)
        falls_out(list[math.random(#list)])
    end
    local b = beam
    if b then
        if not b.out and T >= b.at then comes_out(b)
        elseif T >= b.over then
            soft(b)
            beam, next_beam = nil, T + 2.5
        end
    elseif phase == "lotta" and r >= 2 and T > next_beam then
        pushes(list)
        next_beam = T + (if r == 3 then 16 else 3)
    end
    T_STEP = dt
    moves(list, dt)
    flies()
    lisandra()
    if R.weak(I, T) ~= told_weak then
        told_weak = not told_weak
        if told_weak then says(0, "Di là l'hanno incrinato. Colpite adesso, vale di più!") end
        sends()
    end
    posts -= dt
    if posts <= 0 then
        posts = 0.05
        if calling() then B.tells(I, string.format("cimi_voce\t%.2f\t%.2f", call.got / P.VOICE, if call.stage == "chiama" then T - call.t else 0)) end
        B.tells(I, string.format("cimi_lei\t%.1f\t%.1f\t%.1f\t%s", X + her.x, her.y, her.z, her.does))
        local text = "conci"
        for _, o in pieces do
            text ..= string.format("\t%d\t%s\t%.1f\t%.1f\t%.1f", o.id, string.sub(o.does, 1, 2), o.x, o.y - G, o.z)
        end
        B.tells(I, text)
    end
    sweep -= dt
    if sweep > 0 then return end
    sweep = 0.5
    sends()
end
return W
