--!strict
-- The way out: with l'Ospite dead the laboratory is about to change phase in
-- the fourth dimension, the alarm says so, and nobody should be in it. North from
-- the gallery, four karts and a road of track pieces out into the dark, which
-- comes down behind whoever drives it, a piece at a time, and keeps no more
-- than a few squares behind the last of them. Whoever falls, or is caught, is
-- back by the karts, and goes again once the others are through. At the end a
-- platform, a look back at what has come up behind, and the way home. ritorno.luau draws what falls,
-- cielo.luau the alarm and the sky come open.
local A = require("./arnesi")
local B = require("./nodi")
local L = require("./layout")
local S = require("./stato")
local D = require("./dado")
local R = require("./stanze")
local M = {}

local FWD = { { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 } }   -- +z, +x, -z, -x
local function right_of(t: number): { number } return FWD[(t + 3) % 4 + 1] end
local LONG: { [string]: number } = { straight2 = 2, straight3 = 3, rise = 2, tilt_in_r = 3, tilt_out_r = 3, bank_r = 3, tilt_in_l = 3, tilt_out_l = 3, bank_l = 3 }
local WAY: { { string } } = {
    { "straight3" }, { "straight3" }, { "tilt_in_r" }, { "bank_r", "r" }, { "tilt_out_r" }, { "straight2" }, { "rise", "up" }, { "straight2" },
    { "tilt_in_l" }, { "bank_l", "l" }, { "tilt_out_l" }, { "rise", "up" }, { "straight3" }, { "rise", "down" },
    { "tilt_in_l" }, { "bank_l", "l" }, { "tilt_out_l" }, { "straight3" }, { "rise", "up" }, { "straight2" },
    { "tilt_in_r" }, { "bank_r", "r" }, { "tilt_out_r" }, { "rise", "down" }, { "straight3" }, { "straight3" },
}
type Square = { x: number, z: number, y: number, step: number }
local squares: { Square } = {}
local pieces: { { number } } = {}          -- by step: x y z, block, facing
local line: { { number } } = {}           -- the middle of the road, square after square: x y z, step
do
    local gx, gz, t, ry = -1, 18, 0, L.GAL + 1
    for n, step in WAY do
        local name, how = step[1], step[2]
        local long = LONG[name]
        local f, r = FWD[t + 1], right_of(t)
        local id = core.node_id("lab:piece_" .. name)
        local function mid(k: number, y: number)
            table.insert(line, { (gx + f[1] * k) * 8 + 4 - r[1] * 4, y, (gz + f[2] * k) * 8 + 4 - r[2] * 4, n })
        end
        if how == "r" or how == "l" then
            for a = 0, long - 1 do
                for b = 0, long - 1 do
                    local off = if how == "r" then a - (long - 2) else a
                    table.insert(squares, { x = gx + f[1] * b - r[1] * off, z = gz + f[2] * b - r[2] * off, y = ry, step = n })
                end
            end
            for k = 0, 1 do mid(k, ry) end
            pieces[n] = { gx * 8, ry, gz * 8, id, (t + 2) % 4 }
            if how == "r" then
                gx, gz = gx + f[1] * (long - 2) + r[1] * (long - 1), gz + f[2] * (long - 2) + r[2] * (long - 1)
                t = (t + 3) % 4
            else
                gx, gz = gx + f[1] * (long - 1) - r[1] * long, gz + f[2] * (long - 1) - r[2] * long
                t = (t + 1) % 4
            end
        else
            local climb = if name == "rise" then 2 else 0
            for k = 0, long - 1 do
                for j = 0, 1 do table.insert(squares, { x = gx + f[1] * k - r[1] * j, z = gz + f[2] * k - r[2] * j, y = if how == "down" then ry - climb else ry, step = n }) end
                mid(k, ry)
            end
            if how == "down" then
                pieces[n] = { (gx + f[1] * (long - 1) - r[1]) * 8, ry - climb, (gz + f[2] * (long - 1) - r[2]) * 8, id, t }
                ry -= climb
            else
                pieces[n] = { gx * 8, ry, gz * 8, id, (t + 2) % 4 }
                if how == "up" then ry += climb end
            end
            gx, gz = gx + f[1] * long, gz + f[2] * long
        end
    end
    M.END = { x0 = math.min(gx, gx - right_of(t)[1]) * 8, z0 = gz * 8, y = ry }
end
local END = M.END
-- The platform, its doorway home facing the road's end, and a lamp here and there over the road.
L.box(END.x0, END.y - 1, END.z0, END.x0 + 15, END.y - 1, END.z0 + 15, B.steel)
L.box(END.x0, END.y - 1, END.z0, END.x0 + 15, END.y - 1, END.z0 + 1, B.hazard)
L.box(END.x0 - 2, END.y, END.z0 + 5, END.x0 - 1, END.y + 3, END.z0 + 9, B.steel)
L.box(END.x0 - 1, END.y, END.z0 + 7, END.x0 - 1, END.y + 1, END.z0 + 7, 0)
for _, q in { 3, 12 } do L.box(END.x0 + q, END.y - 1, END.z0 + 12, END.x0 + q, END.y - 1, END.z0 + 12, B.lampada) end
local lamps: { { number } } = {}
for i, q in line do
    if i % 2 == 0 then
        table.insert(lamps, { math.floor(q[1]), q[2] + 7, math.floor(q[3]), q[4] })
        L.put(math.floor(q[1]), q[2] + 7, math.floor(q[3]), B.lampada)
    end
end
core.set_portal(1, END.x0 - 0.4, END.y + 1, END.z0 + 7.5)
-- What is over the end wins over what a turn left there.
local KARTS = { { -5, 0 }, { -2, 0 }, { 1, 0 }, { 4, 0 } }

local on = false                           -- the way is open
local running, clock, front, falls = false, 0.0, 0.0, {} :: { [number]: boolean }
local place_wait = 0.0
local function lays()
    for n, q in pieces do
        if not falls[n] and core.get_block(q[1], q[2], q[3]) ~= q[4] then core.place_piece(q[1], q[2], q[3], q[4], q[5]) end
    end
end
local function karts()
    for _, k in KARTS do
        local x, z = k[1], 141
        if core.get_block(x, L.GAL + 1, z) ~= B.kart then
            core.set_block(x, L.GAL + 1, z, B.kart)
            core.set_facing(x, L.GAL + 1, z, 2)
        end
    end
end
local function no_karts()
    for _, k in KARTS do if core.get_block(k[1], L.GAL + 1, 141) == B.kart then core.set_block(k[1], L.GAL + 1, 141, 0) end end
end
local function down(n: number)
    if falls[n] then return end
    falls[n] = true
    local mx, my, mz, k = 0, 0, 0, 0
    for _, q in squares do
        if q.step == n then
            for x = q.x * 8, q.x * 8 + 7 do
                for z = q.z * 8, q.z * 8 + 7 do
                    for y = q.y - 1, q.y + 6 do if core.get_block(x, y, z) ~= 0 then core.set_block(x, y, z, 0) end end
                end
            end
            mx += q.x * 8 + 4; my += q.y; mz += q.z * 8 + 4; k += 1
        end
    end
    for _, q in lamps do if q[4] == n then core.set_block(q[1], q[2], q[3], 0) end end
    A.tell(0, "frana", mx / k, my / k, mz / k)
    A.sound("crollo", mx / k, my / k, mz / k)
end
local function again()
    running, front, falls = false, 0, {}
    for _, q in lamps do core.set_block(q[1], q[2], q[3], B.lampada) end
    lays()
    karts()
end
local function on_foot(p: number)
    local s = A.players[p]
    if s and s.driving then
        s.driving = false
        core.body_drive(p, 0, 0, 0, 0, 0.6, 0)
        core.body_movement(p, 4.8, 8, 0, 8, -25)
        core.body_model(p, core.model_id("lab_core:robot"))
        A.tell(p, "kart", 0)
    end
end
local function back(p: number, why: string)
    on_foot(p)
    core.player_place(p, 0.5, L.GAL + 1, 138.5, 0, 0, 1)
    A.players[p].grace = A.clock + 2
    A.tell(p, "avviso", why)
end
-- How far along the road somebody is, in squares.
local function along(p: number): number
    local x, _, z = core.player_pos(p)
    if x == nil then return 0 end
    local best, far = 0, 14 ^ 2
    for i, q in line do
        local d = (q[1] - x) ^ 2 + (q[3] - z) ^ 2
        if d < far then best, far = i, d end
    end
    return best
end
local siren, sirens = 0.0, 0
function M.opens()
    on = true
    R.want("uscita", 0)
    again()
    A.tell(0, "aperta", 1)
    siren, sirens = 0, 0
    A.tell(0, "fase", if S.is("fuori") then 0 else 1)
end
-- The alarm, for whoever is still inside: the siren, close together at first,
-- what it is about, now and then, and Dado on what that means.
local function alarms(dt: number)
    if S.is("fuori") then return end
    siren -= dt
    if siren > 0 then return end
    siren = if sirens < 5 then 2.2 else 7
    for p in A.players do
        local x, y, z = core.player_pos(p)
        if x and z < 141 then
            core.play_sound("laboratorio:allarme", x, y + 6, z + 5)
            if sirens % 8 == 0 then
                A.tell(p, "avviso", "ALLARME. Il laboratorio sta per subire una variazione di fase nella quarta dimensione. Allontanarsi il più velocemente possibile.")
            end
        end
    end
    sirens += 1
    if not D.up() or running then return end
    if sirens == 3 then D.says("Variazione di fase. Vuol dire che fra poco il laboratorio sarà anche altrove. Con noi dentro.", true)
    elseif sirens == 6 then D.says("Il kart è sulla galleria, a nord. Lo parcheggiavi sempre storto.", true) end
end
function M.stops()
    on = false
    for p in A.players do on_foot(p) end
    running, falls = false, {}
    no_karts()
    R.want("uscita", -1)
    A.tell(0, "aperta", 0)
    A.tell(0, "fase", 0)
end
table.insert(R.used, function(p: number, id: number, x: number, y: number, z: number): boolean
    if id ~= B.kart then return false end
    local s = A.players[p]
    if s.driving or not on then return true end
    if running and front > 2 then
        A.tell(p, "avviso", "La strada è già caduta. Aspetta che gli altri arrivino in fondo.")
        return true
    end
    core.set_block(x, y, z, 0)
    s.driving, s.run = true, 0
    core.body_drive(p, 12, 30, 2.6, 0.6, 1.7, 2.4)
    core.body_movement(p, 6, 24, 0, 8, -25, 10)
    core.body_model(p, core.model_id("lab_core:kart"))
    core.player_place(p, x + 0.5, L.GAL + 1, z + 0.5, 0, 0, 1)
    for from = 1, #line, 20 do             -- a message is 512 bytes at most
        local part = {}
        for i = from, math.min(from + 19, #line) do for k = 1, 3 do table.insert(part, line[i][k]) end end
        A.tell(p, "strada", from, table.concat(part, "\t"))
    end
    A.tell(p, "kart", 1)
    A.sound("motore", x, y, z)
    if not running then
        running, clock, front = true, 0, 0
        A.tell(0, "avviso", "La strada cambia fase dietro di te. Non rallentare!")
        if D.up() then D.says("Io resto. Qualcuno deve tenere accesa la luce.", true) end
    end
    return true
end)

local LOOK = 8.0                           -- this long to look back, before the legs answer again
local function through(p: number)
    local s = A.players[p]
    on_foot(p)
    s.looking = LOOK
    S.set("fuori", "1")
    core.event.emit("keys:ending", { player = p })
    core.body_movement(p, 0, 0, 0, 0, -25)
    -- Off the kart and turned round: the road gone, and what is standing where it was.
    core.player_place(p, END.x0 + 4 + (p % 4) * 2.4, END.y, END.z0 + 5, 0, 0.12, -1)
    A.tell(p, "guarda", END.x0 + 8, END.y - 12, END.z0 - 78)
    core.log(`laboratorio: {s.name} is out`)
end
local said = 0.0
function M.step(dt: number)
    if not on then
        if S.is("vinto") and not S.is("fuori") then
            said += dt
            if said > 8 then
                said = 0
                M.opens()
            end
        end
    else
        alarms(dt)
        place_wait -= dt
        if place_wait <= 0 then
            place_wait = 2
            lays()
            if not running then karts() end
        end
        if running then
            clock += dt
            local last, any = math.huge, false
            for p, s in A.players do
                if s.driving then
                    any = true
                    last = math.min(last, along(p))
                end
            end
            if not any then again()
            else
                -- A few seconds' start; then as fast as a fair driver, and never lost out of sight behind.
                if clock > 5 then front += dt * (if last - front > 7 then 3.4 else 1.75) end
                for i = 1, math.min(math.floor(front), #line) do if line[i + 1] == nil or line[i + 1][4] ~= line[i][4] then down(line[i][4]) end end
                for p, s in A.players do
                    if not s.driving then continue end
                    local x, y, z = core.player_pos(p)
                    if x == nil then continue end
                    if x >= END.x0 and x <= END.x0 + 16 and z >= END.z0 + 0.5 and z <= END.z0 + 16 and y > END.y - 2 then through(p)
                    elseif y < L.GAL - 10 then back(p, "La strada ti è mancata sotto. Il kart è di nuovo lì.") end
                end
            end
        end
    end
    for p, s in A.players do
        if s.looking > 0 then
            s.looking -= dt
            if s.looking <= 0 then
                core.body_movement(p, 4.8, 8, 0, 8, -25)
                A.tell(p, "avviso", "Quella non bussava. Il portale di casa è alle tue spalle, sulla piattaforma.")
            end
        end
    end
end
table.insert(A.comes, function(p: number)
    if not on then return end
    A.tell(p, "aperta", 1)
    A.tell(p, "fase", if S.is("fuori") then 0 else 1)
end)
return M
