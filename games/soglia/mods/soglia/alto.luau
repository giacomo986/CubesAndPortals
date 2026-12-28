--!strict
-- The tallest, on the server (alto_schermo.luau: what is seen of it): the ninth
-- notch, on the ring. The last enemy wears the copy of the engineer it ate, and
-- fights with whoever faces it's own weapons: a blade, and seven tools, one for each
-- of the worlds it lost (TOOLS).
--
-- It guards; a blow of its own that is over leaves its chest open, and that is
-- when it is hurt. Every time its guard is broken the fight falls into one of
-- the seven closed worlds, in the order they were closed. There it has that
-- world's tool alone: once it has missed with it, whoever fought in that world has
-- hold of it, and struck then it loses the tool for good.
--
-- With nothing left in its hands, the pieces of the sentinels come out of it; and half beaten, seven rifts open round it, and
-- whoever has fought is behind them. The players call them, one at a time, and each does again what they did in their own world
-- (alto_tutti.luau: what is seen of it, and where the rifts are). The bride and the groom each keep to their own. Then
-- the lowest point, and he who was eaten holds the cut from inside: the bride and
-- the groom strike from the two sides of the veil and the players in the middle,
-- all on the drum's beat; and somebody pulls the lever down.
--
-- Nobody dies: whoever falls gets up a little further off, and it gets its breath back.
local L = require("./layout")
local M = require("./mondi")
local Y = require("./patto")
local Q = require("./tutti_pianta")
local H = {}
local G = L.G + 1
local N = #M.LIST
local KIND = "soglia:il_piu_alto"
local WHOLE = 1000
local GUARD = 24                            -- points its guard is worth, for one player
local HELD, TAKES = 7.0, 5                  -- how long an ally holds it, and the hits it takes then
local MID = { 0.5, -50.0 }                  -- where on the ring it waits
H.BEAT = 2.1                                -- seconds from one beat of the drum to the next
local BEATS = 4                             -- good ones, all together
H.LEVER = { 5.5, -53.5 }
H.ENDS, H.CAST = 60, 34                     -- how long the end is, and who was in it after that (alto_schermo.luau has the same)

-- On each machine he is whoever looks at him, drawn out (alto_schermo.luau); to the server, the robot everybody is.
core.register_mob(KIND, core.model_id("robot:robot"), WHOLE, 5.0, "worker", 0, 1.6, 1, "", 1, 0, true, 0, false, "soglia:never")
core.register_model("soglia:morte", "morte.gltf")
core.register_item("soglia:arpione", 1)
core.register_model("soglia:arpione_held", "rifle_held.gltf")

type Battle = {
    there: (i: number) -> { number }, sound: (i: number, name: string) -> (), hurts: (p: number, n: number) -> (),
}
type Tool = { kind: string, line: string, held: string, gone: string }
-- By world, as mondi.luau has them: the tool, what is said on falling there, who has hold of it, and what is said when it is gone.
local TOOLS: { Tool } = {
    { kind = "arpione", line = "Vela: «È il mio molo! Fagli lanciare l'arpione a vuoto: la cima la prendo io.»", held = "Vela: «Presa! Tira, brutto... Adesso, colpiscilo!»", gone = "Vela: «L'arpione resta a bordo. Quello buono, almeno.»" },
    { kind = "bombe", line = "Pepe: «Quelle bombe le conosco! Falle scoppiare a vuoto, alla miccia ci penso io.»", held = "Bruno: «Gli sono finite in mano. Io mi sposterei. Tu no: colpisci.»", gone = "Pepe: «Niente più bombe! Non era un gioco. Un po' sì.»" },
    { kind = "falce", line = "Lisandra: «Quella falce non è sua. Saltala, e gliela aggancio.»", held = "Lisandra: «Ferma così. Colpisci, che pesa.»", gone = "Lisandra: «Una falce si impugna con rispetto. La tengo io.»" },
    { kind = "copie", line = "Tobia: «Si è copiato. Male. Lascia fare a chi se ne intende: tu scansali.»", held = "Tobia: «Tre contro... quanti siamo, oggi? Tenetelo. Colpisci pure.»", gone = "Tobia: «Le copie sono un mestiere. Il suo non era il mio.»" },
    { kind = "portali", line = "Dado: «Usa le tue porte. Quando esce e ti manca, gliene chiudo una addosso.»", held = "Dado: «Incastrato. Misura giusta al millimetro. Colpisci.»", gone = "Dado: «Portali sequestrati. Li riavrà alla riconsegna del modulo.»" },
    { kind = "raggio", line = "Un soldato: «Tiratore allo scoperto! Muovetevi, e quando ricarica è nostro!»", held = "Un soldato: «Rossi a destra, blu a sinistra! L'abbiamo inchiodato: colpite!»", gone = "Un soldato: «Arma presa. La mettiamo a verbale. Tutti e due i verbali.»" },
    { kind = "salto", line = "Il vento gira. Fallo saltare a vuoto: lassù c'è chi vola meglio di lui.", held = "La Manta lo prende in volo e lo schiaccia a terra. Adesso!", gone = "Non salta più. La Manta torna fra le nuvole." },
}
type Move = { kind: string, t: number, p: number, n: number, hit: boolean, x: number, z: number, dx: number, dz: number, ox: number, oz: number, a: number, way: number, was: number, high: boolean, told: { [string]: boolean }, struck: { [number]: boolean }, over: number }
type Mark = { kind: string, x: number, z: number, r: number, t: number, n: number, up: number }
local B: Battle
local T = 0.0
local on = false
local phase, since = "", 0.0                -- intro, duello, cade, mondo, preso, torna, ultimo, buio, tiene, leva, fine
local lost, order = 0, {} :: { number }     -- how many tools are gone; the worlds, as they were closed
local where = 0                             -- the world it is fought in now; 0 the ring
local id, twins = 0, {} :: { number }
local x, y, z, yaw = 0.0, 0.0, 0.0, 0.0
local guard, whole, open = 0.0, 1.0, 0.0
local took, last_hit = 0, 0.0
local move: Move? = nil
local cool, turn = 0.0, 0
local clip, item, posed = "", "", 0.0
local marks: { Mark } = {}
local lines: { { t: number, text: string } } = {}
local down: { [number]: number } = {}
local beats, beat, struck_beat = 0, 0.0, false
local lever = false
-- All together. done: who has been called; k: who is at it, 0 nobody, 8 all of them; at: since when; hit: the blow has fallen.
local chorus = { done = {} :: { [number]: boolean }, n = 0, k = 0, at = 0.0, hit = false, idle = 0.0, next = 0.0, seen = false }
local sweep = 0.0
H.finished = function() end

function H.done(): boolean return core.storage_get("alto") == "9" end
function H.on(): boolean return on end
function H.world(): number return if on then where else -1 end
function H.mine(mob: number): boolean return core.mob_kind(mob) == KIND end
-- The ring is empty in the middle from when the body has folded into him.
function H.empty(): boolean return on or H.done() end

local function everybody(): { number }
    local list = {}
    for _, p in core.players() do
        local px = core.player_pos(p)
        if px and M.where(px) == where then table.insert(list, p) end
    end
    return list
end
local function tells(text: string) for _, p in core.players() do core.net.send(p, text) end end
local function says(wait: number, text: string) table.insert(lines, { t = T + wait, text = text }) end
local function sound(name: string, sx: number?, sz: number?) core.play_sound("soglia:" .. name, sx or x, y + 1.5, sz or z) end
local function act(c: string, i: string?)
    local what = i or item
    if T < posed or (c == clip and what == item) then return end
    clip, item = c, what
    core.mob_act(id, c, what)
end
-- A clip once, over what it is doing.
local function pose(c: string, secs: number, mob: number?)
    core.mob_pose(mob or id, c, secs)
    if mob == nil then posed, clip = T + secs, "" end
end

-- The ground there, or nothing where there is none, or something stands on it.
local function floor(px: number, pz: number): number?
    local _, _, _, d = core.raycast(px, G + 2.6, pz, 0, -1, 0, 4)
    if d == nil then return nil end
    local at = G + 2.6 - d
    return if at > G + 1.1 then nil else at
end
-- How far it goes: the ring's own ground, or a piece of an arena.
local function middle(): (number, number, number, number)
    if where == 0 then return MID[1], MID[2], 30, 14 end
    local X = M.LIST[where].x + 0.5
    if where == 1 then return X, 20, 10, 5 end
    return X, 13, 13, 9
end
local function inside(px: number, pz: number): (number, number)
    if where == 0 then
        local d = math.sqrt(px * px + pz * pz)
        local k = math.clamp(d, 35, 63) / math.max(d, 0.1)
        return px * k, pz * k
    end
    local mx, mz, w, h = middle()
    return math.clamp(px, mx - w, mx + w), math.clamp(pz, mz - h, mz + h)
end
local function stands(px: number, pz: number): (number, number)
    px, pz = inside(px, pz)
    if floor(px, pz) then return px, pz end
    local mx, mz = middle()
    for k = 1, 10 do
        local qx, qz = px + (mx - px) * k / 10, pz + (mz - pz) * k / 10
        if floor(qx, qz) then return qx, qz end
    end
    return mx, mz
end
local function puts() core.mob_place(id, x, y, z) end
local function goes(tx: number, tz: number, speed: number, dt: number): number
    local dx, dz = tx - x, tz - z
    local d = math.sqrt(dx * dx + dz * dz)
    if d < 0.05 then return d end
    local s = math.min(d, speed * dt)
    local nx, nz = inside(x + dx / d * s, z + dz / d * s)
    local h = floor(nx, nz)
    if h == nil then
        h = floor(nx, z)
        if h then nz = z else
            h = floor(x, nz)
            nx = x
        end
    end
    if h then x, y, z = nx, h, nz end
    return d
end
local function faces(tx: number, tz: number)
    core.mob_face(id, tx, tz)
    yaw = math.atan2(tx - x, -(tz - z))
end
local function off(p: number): (number?, number, number, number)
    local px, py, pz = core.player_pos(p)
    if px == nil then return nil, 0, 0, 999 end
    return px, py, pz, math.sqrt((px - x) ^ 2 + (pz - z) ^ 2)
end

-- ------------------------------------------------ what it does to players
local function wounds(p: number, n: number, dx: number, dz: number, up: number?)
    local l = math.max(0.1, math.sqrt(dx * dx + dz * dz))
    core.player_launch(p, dx / l * 8, up or 4, dz / l * 8, 0.6)
    B.hurts(p, n)
    if move then move.hit = true end
end
-- Whoever is before it, that near and that wide.
local function slashes(reach: number, wide: number, n: number)
    local fx, fz = math.sin(yaw), -math.cos(yaw)
    for _, p in everybody() do
        local px, py, pz, d = off(p)
        if px == nil or d > reach or math.abs(py - y) > 2.4 then continue end
        if d < 1 or ((px - x) * fx + (pz - z) * fz) / d > wide then wounds(p, n, px - x, pz - z) end
    end
end
local function marks_at(kind: string, px: number, pz: number, r: number, delay: number, n: number, up: number?)
    table.insert(marks, { kind = kind, x = px, z = pz, r = r, t = T + delay, n = n, up = up or 3 })
    tells(string.format("segno\t%s\t%.1f\t%.1f\t%.1f\t%.2f\t%.2f\t%.2f", kind, px, pz, r, T + delay, x, z))
end
local function opens(secs: number)
    move = nil
    open = T + secs
    cool = open + 0.35
    pose("duel_land", 0.42)
    tells(string.format("aaperto\t%.2f", open))
end
local function begins(kind: string, p: number)
    local px, _, pz = core.player_pos(p)
    if px == nil then return end
    move = { kind = kind, t = T, p = p, n = 0, hit = false, x = px, z = pz, dx = 0, dz = -1, ox = x, oz = z, a = 0, way = if math.random() < 0.5 then 1 else -1, was = 0, high = math.random() < 0.45, told = {}, struck = {}, over = 0 }
    turn += 1
    tells(string.format("amossa\t%s\t%.2f", kind, T))
end
-- True once, when the move gets to that second.
local function at(m: Move, u: number, when: number): boolean
    local name = tostring(when)
    if u < when or m.told[name] then return false end
    m.told[name] = true
    return true
end
local function towards(m: Move)
    local px, _, pz = core.player_pos(m.p)
    if px == nil then return end
    local d = math.max(0.1, math.sqrt((px - x) ^ 2 + (pz - z) ^ 2))
    m.x, m.z, m.dx, m.dz = px, pz, (px - x) / d, (pz - z) / d
    faces(px, pz)
end
local function sends(m: Move, to: number) tells(string.format("alinea\t%s\t%.2f\t%.2f\t%.2f\t%.3f\t%.3f\t%.2f\t%.2f", m.kind, T, x, z, m.dx, m.dz, to, y)) end
-- Whoever is on a line from it, that long and that wide, and not behind a wall.
local function line(m: Move, long: number, wide: number, all: (p: number, along: number) -> ())
    local _, _, _, wall = core.raycast(x, y + 1.3, z, m.dx, 0, m.dz, long)
    if wall then long = wall end
    for _, p in everybody() do
        local px, py, pz = core.player_pos(p)
        if px == nil or py > y + 2.6 then continue end
        local dx, dz = px - x, pz - z
        local along = dx * m.dx + dz * m.dz
        if along > 0 and along < long and math.abs(dx * m.dz - dz * m.dx) < wide then all(p, along) end
    end
end
local function untwins()
    for _, t in twins do
        local tx, _, tz = core.mob_pos(t)
        if tx then tells(string.format("asvanisce\t%.1f\t%.1f", tx, tz)) end
        core.mob_remove(t)
    end
    twins = {}
end

-- The moves: u, seconds since it began; each ends with its chest open.
type Does = (m: Move, u: number, dt: number) -> ()
local MOVES: { [string]: Does } = {
    -- Three cuts, the last one slower and longer.
    spada = function(m, u, dt)
        for k, when in { 0.55, 1.2, 2.05 } do
            if at(m, u, when - 0.4) then
                towards(m)
                act("duel_guard", "tools:sword")
                sends(m, T + 0.4)
            end
            if at(m, u, when - 0.18) then
                -- One of two ways, the last always the slow one.
                if k == 3 then pose(if m.way > 0 then "duel_cut3" else "duel_moon", 0.74)
                elseif m.way > 0 then pose("duel_cut" .. k, 0.5)
                else pose(if k == 1 then "duel_sweep" else "duel_spin_r", 0.58) end
            end
            if u > when - 0.14 and u < when + 0.06 then goes(x + m.dx * 3, z + m.dz * 3, if k == 3 then 15 else 11, dt) end
            if at(m, u, when) then
                sound(if k == 3 then "spada_forte" else "spada")
                slashes(if k == 3 then 3.6 else 3.0, 0.3, if k == 3 then 5 else 3)
            end
        end
        if u > 2.5 then opens(1.8) end
    end,
    -- All the way round, along the ground: jumped.
    falce = function(m, u, _)
        if at(m, u, 0) then
            towards(m)
            act("duel_draw", "soglia:falce")
            tells(string.format("afalce\t%.2f\t%.2f\t%.2f", T + 1.15, x, z))
            sound("avviso")
        end
        if at(m, u, 0.75) then pose("duel_falce3", 1.15) end
        if at(m, u, 1.15) then
            sound("sposa_falce")
            for _, p in everybody() do
                local px, py, pz, d = off(p)
                if px and d < 7 and py < y + 0.75 then wounds(p, 6, px - x, pz - z, 6) end
            end
        end
        if u > 1.9 then opens(2.2) end
    end,
    -- Straight at somebody; whoever it takes is pulled in, onto the blade.
    arpione = function(m, u, _)
        if u < 0.6 then
            towards(m)
            act("hold_rifle", "soglia:arpione")
        end
        if at(m, u, 0.6) then sends(m, T + 0.5) end
        if at(m, u, 1.1) then
            pose("fire_rifle", 0.4)
            sound("arpione_spara")
            local got, near = 0, 99.0
            line(m, 24, 1.1, function(p, along) if along < near then got, near = p, along end end)
            m.n = got
            tells(string.format("aarpione\t%.2f\t%.1f\t%.1f\t%.3f\t%.3f\t%.1f\t%d", T, x, z, m.dx, m.dz, if got > 0 then near else 24, if got > 0 then core.player_body(got) else 0))
            if got > 0 then
                m.hit = true
                core.player_launch(got, -m.dx * math.min(15, near * 1.7), 3.5, -m.dz * math.min(15, near * 1.7), 0.7)
                B.hurts(got, 2)
            end
        end
        if m.n > 0 and at(m, u, 1.5) then
            towards(m)
            act("duel_guard", "tools:sword")
            pose("duel_cut3", 0.74)
        end
        if m.n > 0 and at(m, u, 1.85) then
            sound("spada_forte")
            slashes(3.4, 0.2, 4)
        end
        if u > (if m.n > 0 then 2.3 else 1.7) then opens(2.2) end
    end,
    -- Three throws, one at each every time.
    bombe = function(m, u, _)
        for k = 0, 2 do
            if at(m, u, 0.3 + k * 0.6) then
                towards(m)
                act("idle", "soglia:bomba")
                pose("duel_air_hurl", 0.52)
                for _, p in everybody() do
                    local px, _, pz = core.player_pos(p)
                    if px then marks_at("bomba", px, pz, 2.7, 1.35, 6, 8) end
                end
                sound("lancio")
            end
        end
        if u > 3.2 then opens(1.9) end
    end,
    -- Itself three times, round somebody, and all through them at once.
    copie = function(m, u, dt)
        if at(m, u, 0) then
            towards(m)
            local a = math.random() * 2 * math.pi
            sound("scarto")
            for k = 0, 2 do
                local q = a + k * 2 * math.pi / 3
                local px, pz = stands(m.x + math.cos(q) * 6.5, m.z + math.sin(q) * 6.5)
                if k == 0 then
                    x, z = px, pz
                    y = floor(x, z) or y
                else
                    local t = core.spawn_mob(KIND, px, G + 0.05, pz)
                    if t > 0 then
                        core.mob_undying(t)
                        core.mob_act(t, "duel_guard", "tools:sword")
                        core.mob_face(t, m.x, m.z)
                        table.insert(twins, t)
                    end
                end
                tells(string.format("asvanisce\t%.1f\t%.1f", px, pz))
            end
            m.ox, m.oz = x, z
            towards(m)
            act("duel_guard", "tools:sword")
            local ids = ""
            for _, t in twins do
                ids ..= `\t{t}`
                pose("duel_spin_l", 0.64, t)
            end
            pose("duel_spin_l", 0.64)
            tells("afinti" .. ids)
        end
        if at(m, u, 0.95) then
            m.ox, m.oz = x, z
            towards(m)
            sends(m, T + 0.35)
            for _, t in twins do
                local tx, _, tz = core.mob_pos(t)
                if tx then
                    local d = math.max(0.1, math.sqrt((m.x - tx) ^ 2 + (m.z - tz) ^ 2))
                    tells(string.format("alinea\tcopie\t%.2f\t%.2f\t%.2f\t%.3f\t%.3f\t%.2f\t%.2f", T, tx, tz, (m.x - tx) / d, (m.z - tz) / d, T + 0.35, y))
                end
            end
        end
        if at(m, u, 1.22) then
            pose("duel_thrust", 0.6)
            for _, t in twins do pose("duel_thrust", 0.6, t) end
        end
        if u > 1.3 and u < 1.75 then
            local list = everybody()
            local function through(mx: number, mz: number)
                for _, p in list do
                    local px, py, pz = core.player_pos(p)
                    if px and not m.struck[p] and (px - mx) ^ 2 + (pz - mz) ^ 2 < 1.7 and py < y + 2 then
                        m.struck[p] = true
                        wounds(p, 5, px - mx, pz - mz)
                    end
                end
            end
            goes(m.x + m.dx * 7, m.z + m.dz * 7, 27, dt)
            through(x, z)
            for _, t in twins do
                local tx, ty, tz = core.mob_pos(t)
                if tx == nil then continue end
                local dx, dz = m.x - tx, m.z - tz
                local d = math.sqrt(dx * dx + dz * dz)
                if m.told["f" .. t] or d < 0.8 then
                    m.told["f" .. t] = true
                    continue
                end
                core.mob_place(t, tx + dx / d * math.min(d, 27 * dt), ty, tz + dz / d * math.min(d, 27 * dt))
                through(tx, tz)
            end
            if at(m, u, 1.32) then sound("spada_forte") end
        end
        if u > 2.0 then
            untwins()
            opens(2.0)
        end
    end,
    -- Into one opening and out of another, behind somebody; twice.
    portali = function(m, u, _)
        for k = 0, 1 do
            local o = k * 1.75
            if at(m, u, 0.05 + o) then
                towards(m)
                act("hold_pistol", "soglia:raggio")
                tells(string.format("aporta\t1\t%.2f\t%.2f\t%.2f\t%.2f", T, x, z, y))
                sound("portale")
            end
            if at(m, u, 0.4 + o) then
                m.ox, m.oz = x, z
                y = G - 26
                local lx, _, lz = core.player_look(m.p)
                local px, _, pz = core.player_pos(m.p)
                if px and lx then
                    local l = math.max(0.1, math.sqrt(lx * lx + lz * lz))
                    m.a = m.a + 1
                    m.x, m.z = stands(px - lx / l * 2.6, pz - lz / l * 2.6)
                end
                tells(string.format("aporta\t2\t%.2f\t%.2f\t%.2f\t%.2f", T, m.x, m.z, G))
                sound("portale", m.x, m.z)
            end
            if at(m, u, 1.15 + o) then
                x, z = m.x, m.z
                y = floor(x, z) or G
                puts()
                towards(m)
                act("duel_guard", "tools:sword")
                pose(if k == 0 then "duel_cut3" else "duel_bust", 0.78)
            end
            if at(m, u, 1.42 + o) then
                sound("spada_forte")
                slashes(3.4, 0.1, 5)
            end
        end
        if u > 3.7 then opens(2.0) end
    end,
    -- Four shots, each where somebody was a moment before.
    raggio = function(m, u, _)
        for k = 0, 3 do
            local o = 0.45 + k * 0.8
            if at(m, u, o) then
                towards(m)
                act("hold_rifle", "soglia:raggio")
                sends(m, T + 0.5)
            end
            if at(m, u, o + 0.5) then
                pose("fire_rifle", 0.25)
                sound("colpo")
                line(m, 40, 0.8, function(p) wounds(p, 3, m.dx, m.dz, 3) end)
                tells(string.format("sparo\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t3", x, y + 1.5, z, x + m.dx * 40, y + 1.2, z + m.dz * 40))
            end
        end
        if u > 3.9 then opens(1.9) end
    end,
    -- Up out of sight, and down on somebody.
    salto = function(m, u, dt)
        if at(m, u, 0) then
            towards(m)
            m.ox, m.oz = x, z
            act("crouch_idle", "tools:sword")
        end
        if at(m, u, 0.35) then
            act("jump_loop")
            pose("leap", 0.5)
            sound("botto")
        end
        if at(m, u, 1.15) then
            towards(m)
            m.x, m.z = stands(m.x, m.z)
            marks_at("salto", m.x, m.z, 4.4, 1.05, 7, 9)
        end
        if at(m, u, 1.95) then pose("duel_air_slam", 0.56) end
        if u > 0.35 and u < 2.2 then
            local k = (u - 0.35) / 1.85
            y = G + 60 * k * (1 - k)
            if u > 1.15 then
                local f = 1 - math.exp(-dt * 6)
                x, z = x + (m.x - x) * f, z + (m.z - z) * f
            end
        end
        if at(m, u, 2.2) then
            x, z = m.x, m.z
            y = floor(x, z) or G
        end
        if u > 2.5 then opens(2.2) end
    end,
    -- What comes out of it at the end: an arm of the enemy itself, all the way round, low or high.
    braccio = function(m, u, _)
        if at(m, u, 0) then
            towards(m)
            m.a = math.atan2(m.dz, m.dx) + math.pi
            act("war_cry", "")
            tells(string.format("abraccio\t%.2f\t%.2f\t%.2f\t%.2f\t%.3f\t%d\t%d", T + 0.95, T + 2.0, x, z, m.a, m.way, if m.high then 1 else 0))
            sound("tentacolo")
        end
        if at(m, u, 0.72) then pose("duel_whip", 0.72) end
        if u > 0.95 and u < 2.1 then
            local gone = math.clamp((u - 0.95) / 1.05, 0, 1) * 2 * math.pi
            for _, p in everybody() do
                local px, py, pz, d = off(p)
                if px == nil or m.struck[p] or d > 8 then continue end
                local q = (math.atan2(pz - z, px - x) - m.a) * m.way % (2 * math.pi)
                if q < m.was - 0.04 or q > gone + 0.04 then continue end
                local over = py - y
                if if m.high then over < 2.6 and not core.player_crouching(p) else over < 0.7 then
                    m.struck[p] = true
                    wounds(p, 5, px - x, pz - z)
                end
            end
            m.was = gone
        end
        if u > 2.3 then opens(1.6) end
    end,
    -- The wreck's towers, one under each and others about.
    torri = function(m, u, _)
        for k = 0, 2 do
            if at(m, u, 0.2 + k * 0.75) then
                towards(m)
                act("duel_guard", "")
                pose("cast_nova", 0.67)
                for _, p in everybody() do
                    local px, _, pz = core.player_pos(p)
                    if px == nil then continue end
                    marks_at("torre", px, pz, 2.3, 1.15, 5, 10)
                    for _ = 1, 2 do
                        local a, d = math.random() * math.pi * 2, 4.5 + math.random() * 5
                        marks_at("torre", px + math.cos(a) * d, pz + math.sin(a) * d, 2.3, 1.15 + math.random() * 0.5, 5, 10)
                    end
                end
            end
        end
        if u > 3.4 then opens(1.7) end
    end,
}

-- ------------------------------------------------ how it goes on
local function state(): string
    return string.format("alto\t%s\t%.2f\t%d\t%d\t%d\t%.1f\t%.1f\t%.2f\t%d\t%d", phase, since, id, lost, where, guard, whole, open, took, beats)
end
local function phases(name: string)
    phase, since = name, T
    move, open, marks = nil, 0, {}
    untwins()
    tells(state())
end
local function guards()
    whole = (GUARD + 2 * lost) * (0.55 + 0.45 * math.max(1, #everybody()))
    if phase == "ultimo" then whole *= 1.5 end
    guard = whole
end
-- Everybody at a place round there, looking at it.
local function seats(px: number, pz: number, lx: number, lz: number)
    for k, p in core.players() do
        local s = (k - 1) % 4 - (if #core.players() > 1 then 1.5 else 0)
        local sx, sz = stands(px + s * 1.6, pz)
        local d = math.max(0.1, math.sqrt((lx - sx) ^ 2 + (lz - sz) ^ 2))
        core.net.send(p, "nero")
        core.player_place(p, sx, (floor(sx, sz) or G) + 0.05, sz, (lx - sx) / d, 0.05, (lz - sz) / d)
    end
end
local function takes_place(tx: number, tz: number)
    x, z = stands(tx, tz)
    y = floor(x, z) or G
    puts()
end
local function comes()
    if id > 0 and core.mob_pos(id) then return end
    id = core.spawn_mob(KIND, x, y + 0.05, z)
    if id > 0 then
        core.mob_undying(id)
        core.mob_health(id, WHOLE)
        tells(state())                      -- who he is now: each machine draws him as itself
    end
    clip, posed = "", 0
end
local function goes_to(world: number)
    where = world
    local mx, mz = middle()
    if world == 0 then
        takes_place(MID[1], MID[2] + 5)
        seats(MID[1], MID[2] - 7, x, z)
    else
        takes_place(mx, mz - (if world == 1 then 3.5 else 5))
        seats(mx, mz + (if world == 1 then 4 else 5), x, z)
    end
    faces(mx, if world == 0 then MID[2] - 7 else mz + 5)
end
-- The ring again, or the last of it, when nothing is left in its hands.
local function rings()
    goes_to(0)
    if lost < N then
        phases("duello")
        guards()
        cool = T + 1.4
    else
        phases("ultimo")
        guards()
        cool = T + 3
        says(0.4, "Non gli resta niente in mano. Allora smette di fingere di essere uno.")
    end
    tells(state())
end
local function closing_order(): { number }
    local list, has = {}, {}
    for _, w in string.split(core.storage_get("ordine") or "", ",") do
        local i = tonumber(w)
        if i and M.LIST[i] and not has[i] then
            has[i] = true
            table.insert(list, i)
        end
    end
    for i = 1, N do if not has[i] then table.insert(list, i) end end
    return list
end
function H.closed(i: number)
    local was = core.storage_get("ordine") or ""
    core.storage_set("ordine", if was == "" then tostring(i) else was .. "," .. i)
end

-- From the beginning, or with some of the tools gone: k from 0 to 7, 8 the drum, 9 the lever.
function H.starts(k: number?)
    on, where, lines, down = true, 0, {}, {}
    chorus.seen = false
    order = closing_order()
    lost = math.clamp(k or tonumber(core.storage_get("alto")) or 0, 0, N)
    x, z = MID[1], MID[2] + 5
    y = floor(x, z) or G
    comes()
    item = ""
    core.log(`soglia: il più alto, {lost} attrezzi tolti`)
    seats(MID[1], MID[2] - 8, x, z)
    faces(MID[1], MID[2] - 8)
    if k and k > N then
        phases(if k == 8 then "buio" else "leva")
        return
    end
    if lost > 0 then
        rings()
        return
    end
    phases("intro")
    act("idle", "")
    sound("ruggito")
    says(1.8, "Nina: «Capitano... quello ha la sua faccia.»")
    says(5.8, "Vela: «No. Il camice mi arrivava ai piedi. Eri più alto... Eri LUI.»")
    says(10.8, "Bruno: «Il congegno. Me l'ha messo al polso lui, e poi è rimasto lì.»")
    says(15.2, "Qualcosa lo muove da dentro. Ha le tue armi, e le usa da più tempo di te.")
end
function H.resets()
    if id > 0 then core.mob_remove(id) end
    untwins()
    id, on, phase, where = 0, false, "", 0
    core.storage_set("alto", "")
    core.storage_set("ordine", "")
    tells("alto\t\t0\t0\t0\t0\t0\t1\t0\t0\t0")
end
-- Who falls, off the edge or in the fight: up again, further off. True if it has seen to them.
function H.raises(p: number): boolean
    if not on then return false end
    down[p] = T
    local mx, mz, w, h = middle()
    local a = math.random() * 2 * math.pi
    local px, pz = stands(if where == 0 then x + math.cos(a) * 14 else mx + math.cos(a) * w * 0.9, if where == 0 then z - 10 else mz + math.abs(math.sin(a)) * h * 0.9)
    local d = math.max(0.1, math.sqrt((x - px) ^ 2 + (z - pz) ^ 2))
    core.player_place(p, px, (floor(px, pz) or G) + 0.05, pz, (x - px) / d, 0.05, (z - pz) / d)
    core.heal(p, 100)
    core.net.send(p, "nero")
    if phase == "duello" or phase == "ultimo" then guard = math.min(whole, guard + whole * 0.3) end
    return true
end
-- What a line of sight meets of it, and how far.
function H.along(ox: number, oy: number, oz: number, dx: number, dy: number, dz: number, far: number): (number?, number)
    if not on then return nil, far end
    local best, near = nil, far
    local function tries(mob: number)
        local mx, my, mz = core.mob_pos(mob)
        if mx == nil then return end
        my += 1.1
        local d = (mx - ox) * dx + (my - oy) * dy + (mz - oz) * dz
        if d > 0 and d < near and (ox + dx * d - mx) ^ 2 + (oz + dz * d - mz) ^ 2 < 0.8 and math.abs(oy + dy * d - my) < 1.3 then best, near = mob, d end
    end
    tries(id)
    for _, t in twins do tries(t) end
    return best, near
end

-- One hit on it, whatever it was with.
local function struck()
    if T < last_hit + 0.22 then return end
    last_hit = T
    if phase == "tiene" then
        -- On the beat, or not.
        local near = math.abs((T - beat + H.BEAT / 2) % H.BEAT - H.BEAT / 2)
        if T < beat - 0.6 or struck_beat then return end
        if near < 0.62 then
            struck_beat = true
            beats += 1
            tells(string.format("abattito\t%d", beats))
            sound("sposa_falce")
            sound("nocciolo")
            if beats >= BEATS then
                core.log("soglia: il nocciolo del più alto è rotto")
                phases("leva")
            end
        else tells("abattito\t0") end
        return
    end
    if phase == "preso" then
        took += 1
        sound("ferita")
        tells("aferito\t2")
        tells(state())
        return
    end
    if phase ~= "duello" and phase ~= "ultimo" then
        if phase == "mondo" then
            tells("aferito\t0")
            sound("scarto")
        end
        return
    end
    local bare = T < open
    guard -= if bare then 4 else 1
    tells(if bare then "aferito\t1" else "aferito\t0")
    sound(if bare then "ferita" else "lamiera_urto")
    if bare then core.mob_pose(id, "duel_hurt", 0.36) end
end
local function watches()
    local left = core.mob_life(id)
    if left and left < WHOLE then
        core.mob_health(id, WHOLE)
        struck()
    end
    for k = #twins, 1, -1 do
        local t = twins[k]
        local has, tx, tz = core.mob_life(t), 0.0, 0.0
        if has and has < WHOLE then
            local ax, _, az = core.mob_pos(t)
            tx, tz = ax or 0, az or 0
            tells(string.format("asvanisce\t%.1f\t%.1f", tx, tz))
            core.mob_remove(t)
            table.remove(twins, k)
        end
    end
end

-- What it may do now, from there.
local function chooses(list: { number })
    local p = list[turn % #list + 1]
    local _, _, _, d = off(p)
    if phase == "mondo" then
        begins(TOOLS[order[lost + 1]].kind, p)
        return
    end
    local kinds = {}
    if phase == "ultimo" then kinds = { "braccio", "torri", "braccio", "spada" } else for k = lost + 1, N do table.insert(kinds, TOOLS[order[k]].kind) end end
    local kind = kinds[math.random(#kinds)]
    -- A blade every other time, for whoever is near.
    if phase == "duello" and turn % 2 == 0 and d < 7 then kind = "spada" end
    if (kind == "falce" or kind == "braccio") and d > 6.5 then kind = if phase == "ultimo" then "torri" else "spada" end
    begins(kind, p)
end
local function fights(dt: number, list: { number })
    if move then
        local m = move
        local quick = if phase == "ultimo" then 1.1 else 1 + 0.025 * lost
        m.over += dt * quick
        MOVES[m.kind](m, m.over, dt)
        if move == nil and phase == "mondo" then
            -- Missed everybody: they have hold of it.
            if m.hit then
                says(0, "Ti ha preso. Scansalo, e chi ti aiuta potrà afferrarlo.")
                cool = open + 0.6
            else
                took = 0
                phases("preso")
                act("duel_hurt", "")
                says(0, TOOLS[order[lost + 1]].held)
                sound("arpione_prende")
            end
        end
        return
    end
    local p = list[turn % #list + 1]
    local px, _, pz, d = off(p)
    if px == nil then return end
    if T < open then
        act("duel_taunt", "")
        return
    end
    faces(px, pz)
    if T > cool and (d < 16 or phase == "mondo") then chooses(list) return end
    -- Round them, or up to them.
    if d > 6 then
        goes(px, pz, 5.6, dt)
        act("run", "tools:sword")
    elseif d < 2.4 then
        goes(x + (x - px), z + (z - pz), 3, dt)
        act("duel_guard", "tools:sword")
    else
        local s = if turn % 2 == 0 then 1 else -1
        goes(x - (pz - z) / d * s * 2, z + (px - x) / d * s * 2, 2.2, dt)
        act("walk", "tools:sword")
    end
end

local stage: { [string]: boolean } = {}
-- Beaten: it takes everybody by the neck, and there is nothing left to strike it with.
local function darkens()
    phases("buio")
    sound("ruggito")
    act("duel_grab", "")
    -- Where the veil will be, whatever it had got to.
    takes_place(MID[1], MID[2] + 3)
    seats(x, z - 2.6, x, z)
    stage = {}
    says(1.0, "Ti prende. Vi prende tutti. Non c'è più niente con cui colpire.")
    says(6.0, "Poi la mano si ferma. La ferma lui.")
    says(9.0, "È la prima volta che parla: «Adesso. Non lasciarla aperta come ho fatto io.»")
end
local DRUM = { "Da lontano, un tamburo batte il tempo.", "Lisandra: «Io da questa parte. Tu tienilo fermo.»", "Tobia: «Io dall'altra. Ci mando una copia: muore benissimo, è il suo mestiere.»" }
local function lowest(u: number, list: { number })
    -- It has everybody by the neck; then the hand stops.
    for k, p in list do
        core.player_launch(p, 0, 0, 0, 0.2)
        if T % 0.5 < 0.06 then
            local a = (k - 1) * 0.6
            local px, pz = x + math.sin(a) * 2.6, z - math.cos(a) * 2.6
            local qx = core.player_pos(p)
            if qx and (qx - px) ^ 2 > 9 then core.player_place(p, px, y + 0.7, pz, x - px, 0.1, z - pz) end
        end
    end
    if u > 13.5 then
        phases("tiene")
        beats, beat, struck_beat = 0, T + 5, false
        act("crouch_idle", "")
        for k, s in DRUM do says((k - 1) * 3.2 + 0.2, s) end
        beat = T + 9
        for _, p in list do core.net.send(p, "nero") end
        seats(x, z - 3.2, x, z)
        tells(string.format("atempo\t%.2f\t%.2f", beat, H.BEAT))
    end
end
-- ------------------------------------------------ all of them
local CALLED = {
    "Vela: «Fuori dal mio mare!»", "Pepe: «La mia è più grossa della tua!»", "Lisandra: «Alzatevi. Ancora una volta.»", "Tobia: «Tutti e quanti? Tutti e quanti.»",
    "Dado: «Di nuovo sei. Che combinazione.»", "Un soldato: «Tregua confermata. Fuoco!»", "La Manta scende dalle nuvole.",
}
local function chorus_tells()
    local mask = ""
    for k = 1, N do mask ..= if chorus.done[k] then "1" else "0" end
    tells(string.format("atutti\t%d\t%.2f\t%s", chorus.k, chorus.at, mask))
end
local function gathers()
    phases("tutti")
    chorus = { done = {}, n = 0, k = 0, at = T, hit = false, idle = T + 9, next = T + 5, seen = true }
    takes_place(MID[1], MID[2])
    seats(MID[1], MID[2] + 11, x, z)
    faces(MID[1], MID[2] + 11)
    act("duel_guard", "")
    sound("ruggito")
    says(0.3, "Vela: «Ne ha affrontati uno alla volta. Adesso basta.»")
    says(3.4, "Lisandra: «Dall'altra parte c'è qualcuno. Non lo vedo. Però batte lo stesso tempo.»")
    chorus_tells()
end
local function called(k: number)
    if chorus.k > 0 or chorus.done[k] or T < chorus.at + 0.2 or k < 1 or k > N then return end
    chorus.k, chorus.at, chorus.hit = k, T, false
    says(0, CALLED[k])
    sound(if k == 1 then "urlo" elseif k == 7 then "manta_say" else "avviso")
    chorus_tells()
end
function H.calls(p: number, k: number)
    if on and phase == "tutti" and T > since + 1.5 and table.find(everybody(), p) then called(k) end
end
local function all_of_them(list: { number })
    -- It does not stand there: what it still has comes up from under them.
    if T > chorus.next and chorus.k < 8 then
        chorus.next = T + 3.4
        pose("cast_nova", 0.67)
        for _, p in list do
            local px, _, pz = core.player_pos(p)
            if px then marks_at("torre", px, pz, 2.2, 1.3, 3, 8) end
        end
    end
    if chorus.k == 0 then
        if T > chorus.idle then
            -- Somebody goes without being told.
            for _, k in Q.ORDER do
                if not chorus.done[k] then
                    called(k)
                    break
                end
            end
        end
        return
    end
    local long, blow = Q.LONG, Q.HITS
    if chorus.k == 8 then long, blow = Q.ALL, Q.ALL_HITS end
    if not chorus.hit and T >= chorus.at + blow then
        chorus.hit = true
        sound(if chorus.k == 8 then "cannonata" else "botto")
        sound("ferita")
        tells("aferito\t2")
        core.mob_pose(id, "duel_hurt", 0.5)
        if chorus.k < 8 then guard = math.max(1, guard - whole * 0.07) end
    end
    if T < chorus.at + long then return end
    if chorus.k == 8 then
        darkens()
        return
    end
    chorus.done[chorus.k] = true
    chorus.n += 1
    chorus.k, chorus.at, chorus.idle = 0, T, T + 5
    if chorus.n == N then
        chorus.k, chorus.hit = 8, false
        says(0, "Vela: «Adesso. TUTTI!»")
        sound("urlo")
    end
    chorus_tells()
end
function H.pulls(p: number)
    if not on or phase ~= "leva" or lever then return end
    local px, _, pz = core.player_pos(p)
    if px == nil or (px - H.LEVER[1]) ^ 2 + (pz - H.LEVER[2]) ^ 2 > 20 then return end
    lever = true
    phases("fine")
    sound("leva", H.LEVER[1], H.LEVER[2])
    sound("macchina", H.LEVER[1], H.LEVER[2])
    core.log("soglia: la leva è giù")
    if id > 0 then core.mob_remove(id) end
    id = 0
    says(1.4, "Vela: «Ti dovevo un grazie. Ce l'avevo pronto da una vita.»")
    says(6.0, "Guarda verso la voce, poi te. Annuisce. Poi non c'è più nessun taglio, e nemmeno lui.")
    says(11.5, "Il velo cade.")
    says(18.5, "Lisandra: «Sei in ritardo.» Tobia: «Il tempo era fermo. Tecnicamente sono puntuale.»")
    says(26.0, "La Morte: «Non aveva una fine. Gliene avete data una.»")
    Y.won()
    tells(string.format("anime\t%d\t%d\t%d\t%s", Y.souls, Y.need, Y.of, Y.fate))
    if Y.enough() then
        says(32.0, "La Morte guarda la clessidra. La sabbia sale.")
        says(37.0, "La Morte: «Questo non mi era ancora capitato.»")
    else
        says(32.0, "La Morte guarda la clessidra. Ne resta un dito.")
        says(37.0, "La Morte: «Basta per una festa. Le feste mi piacciono. Non mi invitano mai.»")
    end
    says(42.5, "La Morte: «Andate. Qualcuno ha già messo le sedie.»")
    says(48.0, "Nina: «Capitano! La macchina è ferma, e coi suoi pezzi la nave torna come nuova. Anzi, meglio.»")
    says(53.5, "Vela: «Tutti a bordo. C'è un matrimonio, e siamo in ritardo di una vita.»")
end

function H.tick(t: number, dt: number, battle: any)
    T, B = t, battle
    if not on then return end
    local list = everybody()
    local all = core.players()
    if #all == 0 then return end
    -- Whoever comes in late, or is somewhere else, is brought where the others are.
    for _, p in all do
        if not table.find(list, p) and core.player_pos(p) and T > (down[p] or 0) + 1.5 then H.raises(p) end
    end
    for k = #lines, 1, -1 do
        local s = lines[k]
        if T >= s.t then
            table.remove(lines, k)
            tells("dice\t" .. s.text)
        end
    end
    for k = #marks, 1, -1 do
        local m = marks[k]
        if T < m.t then continue end
        table.remove(marks, k)
        sound(if m.kind == "bomba" then "boom" else "botto", m.x, m.z)
        for _, p in list do
            local px, py, pz = core.player_pos(p)
            if px == nil then continue end
            local d = math.sqrt((px - m.x) ^ 2 + (pz - m.z) ^ 2)
            if d < m.r + 0.3 and py < G + 5 then wounds(p, m.n, px - m.x, pz - m.z, m.up) end
        end
    end
    local u = T - since
    if id > 0 and phase ~= "fine" and phase ~= "titoli" then
        comes()
        watches()
    end
    if phase == "intro" then
        if u > 19 then
            phases("duello")
            guards()
            cool = T + 1
            sound("ruggito")
        end
    elseif phase == "duello" or phase == "ultimo" then
        if #list > 0 then fights(dt, list) end
        if guard <= 0 and phase == "duello" then
            phases("cade")
            act("duel_hurt", "")
            sound("crollo")
        elseif phase == "ultimo" and (guard <= 0 or (guard < whole * Q.WHEN and not chorus.seen)) then
            if chorus.seen then darkens() else gathers() end
        end
    elseif phase == "tutti" then all_of_them(list)
    elseif phase == "cade" then
        if u > 1.5 then
            goes_to(order[lost + 1])
            phases("mondo")
            cool, guard = T + 2.2, 0
            says(0.3, TOOLS[order[lost + 1]].line)
        end
    elseif phase == "mondo" then
        if #list > 0 then fights(dt, list) end
    elseif phase == "preso" then
        if took >= TAKES then
            lost += 1
            core.storage_set("alto", tostring(lost))
            core.log(`soglia: il più alto perde {TOOLS[order[lost]].kind}, {lost} su {N}`)
            tells("apersa\t" .. TOOLS[order[lost]].kind)
            says(0, TOOLS[order[lost]].gone)
            sound("campana")
            phases("torna")
        elseif u > HELD then
            phases("mondo")
            cool = T + 0.6
            says(0, "Si è liberato! Fallo sbagliare un'altra volta.")
        end
    elseif phase == "torna" then
        if u > 3.2 then rings() end
    elseif phase == "buio" then lowest(u, list)
    elseif phase == "tiene" then
        if T > beat + H.BEAT / 2 then
            beat += H.BEAT
            struck_beat = false
        end
        if T >= beat and T - dt < beat then sound("giant_step") end
    elseif phase == "leva" then
        lever = false
        act("crouch_idle", "")
        if u > 1 and not stage.leva then
            stage.leva = true
            says(0, "«La leva. Quella che io non ho più toccato.»")
            sound("nocciolo")
        end
    elseif phase == "fine" then
        if u > H.ENDS then
            core.storage_set("alto", "9")
            core.log("soglia: il più alto è finito")
            phases("titoli")
        end
    elseif phase == "titoli" then
        if u > H.CAST then
            on, stage = false, {}
            tells("tacca\t0\t0")
            H.finished()
        end
    end
    if id > 0 and on and phase ~= "fine" and phase ~= "titoli" then puts() end
    sweep -= dt
    if sweep > 0 then return end
    sweep = 0.2
    tells(state())
end
return H
