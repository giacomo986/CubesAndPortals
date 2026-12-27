--!strict
-- The Scarti: what falls off l'Ospite and goes on by itself, the size of a dog,
-- half of it in a direction there is none of here. Now and then most of it goes
-- there, and a shot finds nothing: it is hit when it is whole. Each crouches
-- before it leaps, with a red line where it will come down, and never more than
-- two do so at once. There are so many and no more, and they leave shells.
local A = require("./arnesi")
local D = require("./dado")
local M = {}
for _, n in { "scarto", "scarto_vago" } do
    core.register_mob("laboratorio:" .. n, core.register_model("laboratorio:" .. n, n .. ".gltf"), 24, 5.0, "worker", 0, 1, 1, "", 1, nil, false, nil, false, "mod:never")
end
type One = { id: number, does: string, t: number, x: number, y: number, z: number, tx: number, ty: number, tz: number, who: number, vague: boolean, blink: number, hits: number, struck: boolean, act: string }
local all: { One } = {}

function M.count(): number return #all end
function M.clear()
    for _, s in all do core.mob_remove(s.id) end
    all = {}
end
function M.comes(x: number, y: number, z: number)
    local id = core.spawn_mob("laboratorio:scarto", x, y, z)
    if id == 0 then return end
    A.tell(0, "varco", x, y, z)
    A.sound("scarto", x, y, z)
    table.insert(all, { id = id, does = "nasce", t = 0.8, x = x, y = y, z = z, tx = x, ty = y, tz = z, who = 0, vague = false, blink = 3 + math.random() * 3, hits = 0, struck = false, act = "" })
end
local function act(s: One, clip: string)
    if s.act ~= clip then
        s.act = clip
        core.mob_act(s.id, clip, "")
    end
end
local function vague(s: One, on: boolean)
    if s.vague == on then return end
    s.vague = on
    core.mob_become(s.id, if on then "laboratorio:scarto_vago" else "laboratorio:scarto")
    core.mob_undying(s.id, on)
    s.act = ""
end
-- The nearest to a place, of those that are whole; and which it is.
function M.near(x: number, y: number, z: number, far: number): (number?, number, number, number)
    local best, bx, by, bz, id = far, nil :: number?, 0.0, 0.0, 0
    for _, s in all do
        local d = math.sqrt((s.x - x) ^ 2 + (s.y - y) ^ 2 + (s.z - z) ^ 2)
        if not s.vague and s.does ~= "nasce" and d < best then best, bx, by, bz, id = d, s.x, s.y + 0.5, s.z, s.id end
    end
    return bx, by, bz, id
end
-- Whoever it goes for: a player, or Dado if he is nearer.
local function prey(s: One): (number, number?, number, number)
    local p, far = A.nearest(s.x, s.y, s.z)
    if D.up() then
        local x, y, z = D.place()
        if math.sqrt((x - s.x) ^ 2 + (y - s.y) ^ 2 + (z - s.z) ^ 2) < far * 0.8 then return -1, x, y, z end
    end
    if p == 0 then return 0, nil, 0, 0 end
    return p, core.player_pos(p)
end
function M.step(dt: number)
    local busy = 0
    for _, s in all do if s.does == "punta" or s.does == "salto" then busy += 1 end end
    for i = #all, 1, -1 do
        local s = all[i]
        local x, y, z = core.mob_pos(s.id)
        if x == nil or y < 5 then
            if x then core.mob_remove(s.id) end
            table.remove(all, i)
            A.sound("scarto_giu", s.x, s.y, s.z)
            A.tell(0, "schizzo", s.x, s.y + 0.5, s.z)
            if y == nil or y >= 5 then A.drop(if math.random() < 0.3 then "medkit" elseif math.random() < 0.6 then "shells" else "bullets", s.x, s.y, s.z) end
            continue
        end
        s.x, s.y, s.z = x, y, z
        s.t -= dt
        s.blink -= dt
        if s.blink <= 0 then
            if s.vague then
                vague(s, false)
                s.blink = 3.5 + math.random() * 3
            elseif s.does == "va" then
                vague(s, true)
                s.blink = 1.3
            else s.blink = 0.4 end
        end
        if s.t > 0 and s.does ~= "salto" then continue end
        if s.does == "nasce" or s.does == "posa" or s.does == "va" then
            s.does, s.t = "va", 0.35
            local who, px, py, pz = prey(s)
            if px == nil then continue end
            local far = math.sqrt((px - x) ^ 2 + (pz - z) ^ 2)
            if far < 5.5 and math.abs(py - y) < 2 and busy < 2 and not s.vague then
                busy += 1
                local k = math.min(5.5, far + 1) / math.max(far, 0.1)
                s.does, s.t, s.who, s.struck = "punta", 0.7, who, false
                s.tx, s.ty, s.tz = x + (px - x) * k, py, z + (pz - z) * k
                core.mob_goto(s.id, math.floor(x), math.floor(y), math.floor(z))
                core.mob_face(s.id, px, pz)
                act(s, "punta")
                A.tell(0, "riga", x, y, z, s.tx, s.tz, 0.7)
            else
                act(s, "")
                -- Round them, each its own way, and not all in one heap.
                local a = s.id * 2.4
                core.mob_goto(s.id, math.floor(px + math.cos(a) * 2.6), math.floor(py), math.floor(pz + math.sin(a) * 2.6))
            end
        elseif s.does == "punta" then
            s.does, s.t = "salto", 0.55
            act(s, "salto")
            core.mob_velocity(s.id, (s.tx - x) / 0.5, 5.6, (s.tz - z) / 0.5)
            A.sound("scarto", x, y, z)
        elseif s.does == "salto" then
            if not s.struck then
                for p in A.players do
                    local px, py, pz = core.player_pos(p)
                    if px and (px - x) ^ 2 + (pz - z) ^ 2 < 1.4 ^ 2 and math.abs(py + 0.8 - y) < 1.6 then
                        s.struck = true
                        local l = math.max(math.sqrt((px - x) ^ 2 + (pz - z) ^ 2), 0.1)
                        A.hurts(p, 3, (px - x) / l, (pz - z) / l, 4)
                        break
                    end
                end
                if not s.struck and D.up() then
                    local dx, dy, dz = D.place()
                    if (dx - x) ^ 2 + (dz - z) ^ 2 < 1.4 ^ 2 and math.abs(dy - y) < 1.6 then
                        s.struck = true
                        D.hit(dx - x, dz - z)
                    end
                end
            end
            if s.t <= 0 then
                s.does, s.t = "posa", 1.2
                act(s, "")
            end
        end
    end
end
return M
