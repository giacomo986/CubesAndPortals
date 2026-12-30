--!strict
-- What the tallest calls in, out of spite, after each fold (alto.luau): the dead of the valley, then the scraps of the
-- laboratory, then the squalls of the islands. They are pieces of him: each one put down costs him some of his guard, and
-- when he goes down they all come apart. And whoever the players helped, who come in after them: here only whom each of
-- them goes for, and what the blow is worth (alto_aiuti.luau: what is seen of it).
local L = require("./layout")
local Q = require("./piega")
local W = {}
local G = L.G + 1
local CX, CZ = Q.AT[1], Q.AT[2]
local EDGE = Q.HALF - 2.2                   -- how far from the middle any of them gets
type Kind = { name: string, model: string, file: string, life: number, speed: number, hover: number, dies: string }
-- After the first fold, the second and the third.
local KINDS: { Kind } = {
    { name = "soglia:alto_morto", model = "soglia:zombie", file = "zombie.gltf", life = 14, speed = 3.2, hover = 0, dies = "zombie_death" },
    { name = "soglia:alto_scarto", model = "soglia:scarto", file = "scarto.gltf", life = 7, speed = 4.6, hover = 0, dies = "scarto_giu" },
    { name = "soglia:alto_vento", model = "soglia:squall", file = "squall.gltf", life = 7, speed = 5, hover = 2.5, dies = "squall_death" },
}
for _, k in KINDS do
    core.register_mob(k.name, core.register_model(k.model, k.file), k.life, k.speed, "worker", 0, 1.6, 1, "", 1, 0, false, k.hover, false, "soglia:never")
end
local FIRST, MOST, ABOUT = 4, 10, 3         -- how many at once (and one for each player), how many in all, how many he keeps about him
type Foe = { id: number, k: number, x: number, y: number, z: number, t: number, does: string, tx: number, tz: number, struck: boolean }
type Aid = { n: number, next: number, at: number, foe: number, x: number, z: number }
export type Fight = {
    hurts: (p: number, n: number) -> (), tells: (text: string) -> (), sound: (name: string, x: number, z: number) -> (),
    -- One of his pieces is down; an ally's blow on him, and whether there is anything there to strike, and where.
    broken: () -> (), strikes: () -> (), him: () -> (number?, number),
}
local foes: { Foe } = {}
local aids: { Aid } = {}
local wave, left, next_foe, sweep = 0, 0, 0.0, 0.0
local T = 0.0

function W.mine(id: number): boolean
    local kind = core.mob_kind(id)
    for _, k in KINDS do if kind == k.name then return true end end
    return false
end
function W.count(): number return #foes end
function W.along(ox: number, oy: number, oz: number, dx: number, dy: number, dz: number, far: number): (number?, number)
    local best, near = nil, far
    for _, f in foes do
        local up = if f.k == 2 then 0.7 else 1.0
        local d = (f.x - ox) * dx + (f.y + up - oy) * dy + (f.z - oz) * dz
        if d > 0 and d < near and (ox + dx * d - f.x) ^ 2 + (oz + dz * d - f.z) ^ 2 < 0.6 and math.abs(oy + dy * d - f.y - up) < 1.2 then best, near = f.id, d end
    end
    return best, near
end
local function apart(F: Fight, f: Foe)
    F.tells(string.format("asvanisce\t%.1f\t%.1f", f.x, f.z))
    if core.mob_pos(f.id) then core.mob_remove(f.id) end
end
-- He is down, and what is made of him with him.
function W.breaks(F: Fight)
    for _, f in foes do apart(F, f) end
    foes, left = {}, 0
end
-- Nobody any more, on either side.
function W.clears()
    for _, f in foes do if core.mob_pos(f.id) then core.mob_remove(f.id) end end
    foes, aids, left, wave = {}, {}, 0, 0
end
-- After that many folds.
function W.calls(n: number, t: number, players: number)
    T, wave = t, n
    left, next_foe = MOST + 2 * players, t + 0.7
    for i = 1, n do
        for k, who in Q.HELP[i] do
            local here = false
            for _, a in aids do here = here or a.n == who end
            if not here then table.insert(aids, { n = who, next = t + (if i == n then 4.6 + k * 1.1 else 1.5 + k), at = 0, foe = 0, x = 0, z = 0 }) end
        end
    end
end
-- Those who are there, as bits; for whoever draws them.
local function sends(F: Fight)
    local ids = ""
    for _, f in foes do ids ..= `\t{f.id}` end
    F.tells("aondata" .. ids)
    local list = ""
    for _, a in aids do list ..= `\t{a.n}` end
    F.tells("aalleati" .. list)
end
local function spawns(F: Fight, list: { number }, hx: number, hz: number)
    local a = math.random() * 2 * math.pi
    local r = 3 + math.random() * 4
    local x, z = math.clamp(hx + math.cos(a) * r, CX - EDGE, CX + EDGE), math.clamp(hz + math.sin(a) * r, CZ - EDGE, CZ + EDGE)
    for _, p in list do
        local px, _, pz = core.player_pos(p)
        if px and (px - x) ^ 2 + (pz - z) ^ 2 < 12 then return end      -- not on top of anybody: next time
    end
    local k = KINDS[wave]
    local y = G + 0.05 + (if k.hover > 0 then 4 + math.random() * 3 else 0)
    local id = core.spawn_mob(k.name, x, y, z)
    if id <= 0 then return end
    left -= 1
    table.insert(foes, { id = id, k = wave, x = x, y = y, z = z, t = T + 0.7, does = "", tx = 0, tz = 0, struck = false })
    F.tells(string.format("asvanisce\t%.1f\t%.1f", x, z))
    F.sound("scarto", x, z)
end
local function nearest(list: { number }, x: number, z: number): (number, number, number, number, number)
    local who, bx, by, bz, best = 0, 0.0, 0.0, 0.0, 1e9
    for _, p in list do
        local px, py, pz = core.player_pos(p)
        if px and (px - x) ^ 2 + (pz - z) ^ 2 < best then who, bx, by, bz, best = p, px, py, pz, (px - x) ^ 2 + (pz - z) ^ 2 end
    end
    return who, bx, by, bz, math.sqrt(best)
end
-- The dead walk up and swing; the scraps crouch and leap; the squalls come down on one and away again.
type Goes = (F: Fight, f: Foe, list: { number }, dt: number) -> ()
local GOES: { Goes } = {
    function(F, f, list)
        if T < f.t then return end
        local who, px, py, pz, d = nearest(list, f.x, f.z)
        if who == 0 then return end
        if f.does == "swings" then
            f.does, f.t = "", T + 0.9
            core.mob_act(f.id, "")
            if d < 2.3 and math.abs(py - f.y) < 1.8 then F.hurts(who, 2) end
        elseif d < 1.8 then
            f.does, f.t = "swings", T + 0.45
            core.mob_face(f.id, px, pz)
            core.mob_act(f.id, "throw")
        else
            f.t = T + 0.4
            core.mob_goto(f.id, math.floor(px), G, math.floor(pz))
        end
    end,
    function(F, f, list)
        if f.does == "leaps" and not f.struck then
            local who, _, py, _, d = nearest(list, f.x, f.z)
            if who > 0 and d < 1.2 and math.abs(py - f.y) < 1.6 then
                f.struck = true
                F.hurts(who, 2)
            end
        end
        if T < f.t then return end
        local who, px, _, pz, d = nearest(list, f.x, f.z)
        if f.does == "aims" then
            f.does, f.t, f.struck = "leaps", T + 0.5, false
            core.mob_act(f.id, "salto")
            core.mob_velocity(f.id, (f.tx - f.x) / 0.46, 5.0, (f.tz - f.z) / 0.46)
        elseif f.does == "leaps" then
            f.does, f.t = "", T + 0.7 + math.random() * 0.6
            core.mob_act(f.id, "")
        elseif who > 0 and d < 3.8 then
            local u = math.min(3.8, d + 0.7) / math.max(d, 0.1)
            f.does, f.t, f.tx, f.tz = "aims", T + 0.55, f.x + (px - f.x) * u, f.z + (pz - f.z) * u
            core.mob_goto(f.id, math.floor(f.x), G, math.floor(f.z))
            core.mob_face(f.id, px, pz)
            core.mob_act(f.id, "punta")
        elseif who > 0 then
            f.t = T + 0.3
            core.mob_goto(f.id, math.floor(px), G, math.floor(pz))
        end
    end,
    function(F, f, list, dt)
        local who, px, py, pz, _ = nearest(list, f.x, f.z)
        if who == 0 then return end
        local away = T < f.t
        local tx, ty, tz = px, py + 0.6, pz
        if away then tx, ty, tz = f.tx, G + 6, f.tz end
        local dx, dy, dz = tx - f.x, ty - f.y, tz - f.z
        local d = math.max(0.1, math.sqrt(dx * dx + dy * dy + dz * dz))
        local s = math.min(d, (if away then 6.5 else 5.4) * dt)
        core.mob_place(f.id, f.x + dx / d * s, math.max(G + 0.6, f.y + dy / d * s), f.z + dz / d * s)
        core.mob_face(f.id, px, pz)
        if not away and d < 1.7 then
            local a = math.random() * 2 * math.pi
            f.t, f.tx, f.tz = T + 2.0 + math.random(), CX + math.cos(a) * 9, CZ + math.sin(a) * 9
            F.sound("squall_say", f.x, f.z)
            core.player_launch(who, dx / d * 8, 4, dz / d * 8, 0.6)
            F.hurts(who, 2)
        end
    end,
}
local function helps(F: Fight)
    for _, a in aids do
        if a.at > 0 then
            if T < a.at + Q.HITS then continue end
            a.at, a.next = 0, T + 2.4 + math.random() * 1.8
            if a.foe == 0 then
                F.strikes()
                continue
            end
            -- Where it is by now, and whatever is next to it.
            local x, z = a.x, a.z
            for _, f in foes do if f.id == a.foe then x, z = f.x, f.z end end
            for _, f in foes do if (f.x - x) ^ 2 + (f.z - z) ^ 2 < 5 then core.mob_hurt(f.id, 20, x, z) end end
            continue
        end
        if T < a.next then continue end
        local post = Q.POSTS[a.n]
        local px, pz = CX + post[1], CZ + post[2]
        local best = 1e9
        a.foe = 0
        -- Now and then at him, whoever else is about.
        local hx, hz = F.him()
        local bold = hx ~= nil and math.random() < 0.3
        for _, f in foes do
            if bold then break end
            -- Not one that another of them has.
            local had = false
            for _, b in aids do had = had or (b ~= a and b.at > 0 and b.foe == f.id) end
            local d = (f.x - px) ^ 2 + (f.z - pz) ^ 2
            if not had and T > f.t - 0.2 and d < best then a.foe, a.x, a.z, best = f.id, f.x, f.z, d end
        end
        if a.foe == 0 then
            if hx == nil or (#foes > 0 and not bold) then
                a.next = T + 0.5
                continue
            end
            a.x, a.z = hx, hz
        end
        a.at = T
        F.tells(string.format("aaiuto\t%d\t%.2f\t%d\t%.1f\t%.1f", a.n, T, a.foe, a.x, a.z))
    end
end
-- `fighting`: he is on his feet.
function W.tick(t: number, dt: number, list: { number }, F: Fight, fighting: boolean)
    T = t
    for k = #foes, 1, -1 do
        local f = foes[k]
        local x, y, z = core.mob_pos(f.id)
        if x == nil or y < G - 4 then
            table.remove(foes, k)
            F.sound(KINDS[f.k].dies, f.x, f.z)
            apart(F, f)
            if x == nil and fighting then F.broken() end
            continue
        end
        f.x, f.y, f.z = x, y, z
        GOES[f.k](F, f, list, dt)
    end
    if fighting and wave > 0 then
        if left > 0 and T > next_foe and #foes < FIRST + #list then
            -- The first of them one after another, and then one whenever there are few.
            next_foe = T + (if left > MOST + 2 * #list - FIRST - #list then 0.4 else 3.2)
            if left > MOST + 2 * #list - FIRST - #list or #foes < ABOUT then
                local hx, hz = F.him()
                spawns(F, list, hx or CX, if hx then hz else CZ)
            end
        end
        helps(F)
    end
    sweep -= dt
    if sweep > 0 then return end
    sweep = 0.2
    if #foes > 0 or #aids > 0 then sends(F) end
end
return W
