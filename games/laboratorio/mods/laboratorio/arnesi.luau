--!strict
-- Who is here and what they carry: the seven tools of the seven worlds, the
-- guns' shots, the two portals each player has, the torch, the frost, and what
-- lies about to be picked up. The other files ask to be told (A.shots,
-- A.torches, A.frosts, A.words) and say where somebody is put back.
local B = require("./nodi")
local L = require("./layout")
local A = {}

export type Portal = { x: number, y: number, z: number, axis: number, sign: number, cells: { { number } }, face: number, idx: number }
export type P = { name: string, blue: Portal?, orange: Portal?, firing: boolean, next: number, torch: number, frost: number, burnt: number,
                  shells: number, bullets: number, dry: boolean, hp: number, grace: number, holding: number, driving: boolean, looking: number, run: number, hooked: number, still: number, coil: boolean }
A.players = {} :: { [number]: P }
A.clock = 0.0
A.EYE = 1.5

A.shots = {} :: { (p: number, ox: number, oy: number, oz: number, dx: number, dy: number, dz: number, far: number, damage: number) -> boolean }
A.torches = {} :: { (p: number, x: number, y: number, z: number, dx: number, dy: number, dz: number) -> () }
A.frosts = {} :: { (p: number, x: number, y: number, z: number) -> () }
A.words = {} :: { [string]: (p: number, w: { string }) -> () }
A.comes = {} :: { (p: number) -> () }
A.goes = {} :: { (p: number) -> () }
-- Where somebody stands who arrives, or comes back from dying.
A.home = function(_: number): (number, number, number) return 0.5, L.G + 1, 2.5 end :: (number) -> (number, number, number)
-- How much of what is found, against what a fight asks for.
local MAX = { shells = 40, bullets = 300 }

function A.tell(p: number, ...: any)
    local out = { ... }
    for i, v in out :: { any } do out[i] = if type(v) == "number" then string.format("%.2f", v) else tostring(v) end
    core.net.send(p, table.concat(out, "\t"))
end
function A.count(): number
    local n = 0
    for _ in A.players do n += 1 end
    return n
end
function A.sound(name: string, x: number, y: number, z: number) core.play_sound("laboratorio:" .. name, x, y, z) end

-- The nearest player there is, and how far; not one just back from dying.
function A.nearest(x: number, y: number, z: number): (number, number)
    local best, far = 0, math.huge
    for p, s in A.players do
        if A.clock < s.grace or s.looking > 0 then continue end
        local ax, ay, az = core.player_pos(p)
        if ax then
            local d = math.sqrt((ax - x) ^ 2 + (ay - y) ^ 2 + (az - z) ^ 2)
            if d < far then best, far = p, d end
        end
    end
    return best, far
end
-- A blow, taken once in a moment, that throws them that way.
function A.hurts(p: number, n: number, fx: number?, fz: number?, push: number?): boolean
    local s = A.players[p]
    if s == nil or A.clock < s.grace or s.driving or s.looking > 0 then return false end
    s.grace = A.clock + 0.7
    s.hooked = 0
    core.damage(p, n)
    if push and core.player_pos(p) then core.player_launch(p, (fx or 0) * push, 5, (fz or 0) * push, 0.4) end
    A.tell(p, "colpito")
    return true
end

-- ------------------------------------------------------------------ the bag
A.TOOLS = { "lab:portal_gun", "lab:pistol", "lab:shotgun", "lab:rope_gun", "lab:torch", "lab:frost", "lab:chaingun" }
A.TOOL_OF = { chambers = { "lab:portal_gun" }, arena = { "lab:pistol", "lab:shotgun" }, parkour = { "lab:rope_gun" }, backrooms = { "lab:torch" },
              arpg = { "lab:frost" } } :: { [string]: { string } }
function A.give(p: number, world: string): boolean
    local got = false
    for _, t in A.TOOL_OF[world] or {} do
        if core.bag_count(p, t) == 0 then
            core.give_item(p, t, 1)
            got = true
        end
    end
    return got
end
function A.give_all(p: number) for w in A.TOOL_OF do A.give(p, w) end end
function A.take_all(p: number) for _, t in A.TOOLS do if core.bag_count(p, t) > 0 then core.take_item(p, t, 9) end end end

local GUNS: { [string]: any } = {
    pistol = { every = 0.28, pellets = 1, damage = 6, spread = 0.008, range = 80 },
    shotgun = { every = 0.85, pellets = 9, damage = 4, spread = 0.05, range = 40, ammo = "shells" },
    chaingun = { every = 1 / 12, pellets = 1, damage = 4, spread = 0.025, range = 80, ammo = "bullets" },
}
local function ammo(p: number, s: P) A.tell(p, "colpi", s.shells, s.bullets) end
local function gun_of(p: number): (string?, any)
    local name = string.match(core.held_item(p), "^lab:(%a+)$")
    if name and GUNS[name] then return name, GUNS[name] end
    return nil, nil
end
local function fire(p: number, s: P)
    local name, g = gun_of(p)
    if name == nil then
        s.firing = false
        return
    end
    s.next = A.clock + g.every
    if g.ammo then
        if (s :: any)[g.ammo] <= 0 then
            if not s.dry then
                s.dry = true
                A.tell(p, "vuoto")
            end
            return
        end
        (s :: any)[g.ammo] -= 1
        ammo(p, s)
    end
    local x, y, z = core.player_pos(p)
    local dx, dy, dz = core.player_look(p)
    if x == nil or dx == nil then return end
    for _ = 1, g.pellets do
        local jx = dx + (math.random() * 2 - 1) * g.spread
        local jy = dy + (math.random() * 2 - 1) * g.spread
        local jz = dz + (math.random() * 2 - 1) * g.spread
        local l = math.sqrt(jx * jx + jy * jy + jz * jz)
        jx, jy, jz = jx / l, jy / l, jz / l
        local _, _, _, wall = core.raycast(x, y + A.EYE, z, jx, jy, jz, g.range)
        local far = math.min(wall or g.range, g.range)
        local taken = false
        for _, fn in A.shots do
            if fn(p, x, y + A.EYE, z, jx, jy, jz, far, g.damage) then
                taken = true
                break
            end
        end
        if not taken then core.shoot(x, y + A.EYE, z, jx, jy, jz, g.range, g.damage) end
    end
    A.tell(p, "sparo", name)
end
-- How near a line comes to a place, and how far along it that is.
function A.near_line(ox: number, oy: number, oz: number, dx: number, dy: number, dz: number, x: number, y: number, z: number): (number, number)
    local vx, vy, vz = x - ox, y - oy, z - oz
    local along = vx * dx + vy * dy + vz * dz
    return math.sqrt((vx - dx * along) ^ 2 + (vy - dy * along) ^ 2 + (vz - dz * along) ^ 2), along
end

-- What lies on the floor: shells, bullets, a medkit, the chaingun.
type Drop = { id: number, what: string, x: number, y: number, z: number, at: number }
local PICKUP = "laboratorio:raccolta"
core.ecs.component(PICKUP, { "t" })
local drops: { Drop } = {}
local MODEL: { [string]: string } = { shells = "lab_core:ammo_shells", bullets = "lab_core:ammo_bullets", medkit = "lab_core:medkit", chaingun = "lab:chaingun_held" }
function A.drop(what: string, x: number, y: number, z: number)
    local id = core.ecs.spawn(PICKUP, x, y + 0.3, z)
    if id == nil then return end
    core.ecs.visible(id, true)
    core.ecs.model(id, core.model_id(MODEL[what]))
    table.insert(drops, { id = id, what = what, x = x, y = y, z = z, at = A.clock })
end
function A.sweep_drops()
    for _, d in drops do core.ecs.kill(d.id) end
    drops = {}
end
local function takes(p: number, s: P, what: string): boolean
    if what == "medkit" then
        if core.health(p) >= 20 then return false end
        core.heal(p, 8)
    elseif what == "shells" then
        if s.shells >= MAX.shells then return false end
        s.shells = math.min(MAX.shells, s.shells + 8)
    elseif what == "bullets" then
        if s.bullets >= MAX.bullets then return false end
        s.bullets = math.min(MAX.bullets, s.bullets + 60)
    else
        if core.bag_count(p, "lab:chaingun") == 0 then core.give_item(p, "lab:chaingun", 1) end
        s.bullets = math.min(MAX.bullets, s.bullets + 100)
    end
    ammo(p, s)
    A.tell(p, "preso", what)
    return true
end
local function step_drops()
    for i = #drops, 1, -1 do
        local d = drops[i]
        local gone = A.clock - d.at > 60
        if not gone then
            for p, s in A.players do
                local x, y, z = core.player_pos(p)
                if x and (x - d.x) ^ 2 + (z - d.z) ^ 2 < 2.2 and math.abs(y - d.y) < 2 and takes(p, s, d.what) then
                    gone = true
                    break
                end
            end
        end
        if gone then
            core.ecs.kill(d.id)
            table.remove(drops, i)
        end
    end
end

-- -------------------------------------------------------------- the portals
-- The test chambers' gun: two white panels one over the other, left blue, right
-- orange, a pair for each player. A net does not stop it.
local function solid(x: number, y: number, z: number): boolean return core.node_solid(core.get_block(x, y, z)) end
local function white(a: number, b: number, c: number): boolean
    local k = core.get_block(a, b, c)
    return k == B.panel or k == B.shell_low or k == B.shell_high
end
local function aim(p: number): Portal?
    local x, y, z = core.player_pos(p)
    local dx, dy, dz = core.player_look(p)
    if x == nil or dx == nil then return nil end
    local l = math.sqrt(dx * dx + dy * dy + dz * dz)
    dx, dy, dz = dx / l, dy / l, dz / l
    local ox, oy, oz, gone = x, y + A.EYE, z, 0.0
    local cx: number?, cy, cz, t = nil, 0, 0, 0
    for _ = 1, 4 do
        local a, b, c, d = core.raycast(ox, oy, oz, dx, dy, dz, 80 - gone)
        if a == nil then return nil end
        cx, cy, cz, t = a, b, c, d
        if core.get_block(a, b, c) ~= B.rete then break end
        -- Through the net, and on from its far side.
        local step = d + 1.05
        for _ = 1, 40 do
            if core.get_block(math.floor(ox + dx * step), math.floor(oy + dy * step), math.floor(oz + dz * step)) ~= B.rete then break end
            step += 0.1
        end
        ox, oy, oz, gone = ox + dx * step, oy + dy * step, oz + dz * step, gone + step
    end
    if cx == nil then return nil end
    local px, pz = ox + dx * t, oz + dz * t
    local nx, nz = 0, 0
    -- Which side of the block that is: the face the line comes in by.
    if math.abs(px - math.floor(px + 0.5)) < math.abs(pz - math.floor(pz + 0.5)) then nx = if dx > 0 then -1 else 1 else nz = if dz > 0 then -1 else 1 end
    for _, base in { cy - 1, cy } do
        if white(cx, base, cz) and white(cx, base + 1, cz) and not solid(cx + nx, base, cz + nz) and not solid(cx + nx, base + 1, cz + nz) then
            return { x = cx + 0.5 + nx * 0.1, y = base + 1.0, z = cz + 0.5 + nz * 0.1, axis = if nz ~= 0 then 0 else 1, sign = nx + nz,
                     cells = { { cx, base, cz, B.shell_low }, { cx, base + 1, cz, B.shell_high } }, idx = -1,
                     face = if nx > 0 then 0 elseif nx < 0 then 1 elseif nz > 0 then 4 else 5 }
        end
    end
    return nil
end
local function rim(p: number, colour: string, at: Portal?)
    if at then A.tell(0, "bordo", p, colour, at.x, at.y, at.z, at.axis, at.sign) else A.tell(0, "bordo", p, colour) end
end
local function shut(at: Portal?)
    if at == nil then return end
    core.portal_close(at.x, at.y, at.z)
    for _, c in at.cells do core.set_block(c[1], c[2], c[3], B.panel) end
end
function A.close(p: number)
    local s = A.players[p]
    if s == nil then return end
    shut(s.blue)
    shut(s.orange)
    s.blue, s.orange = nil, nil
    rim(p, "blue", nil)
    rim(p, "orange", nil)
end
local function shoot_portal(p: number, s: P, colour: string)
    local at = aim(p)
    if at == nil then return A.tell(p, "fizzle") end
    -- Not over one that is there already, anybody's.
    for q, o in A.players do
        for _, there in { o.blue or false, o.orange or false } do
            if there and not (q == p and there == (if colour == "blue" then s.blue else s.orange))
                and math.abs((there :: Portal).x - at.x) + math.abs((there :: Portal).y - at.y) + math.abs((there :: Portal).z - at.z) < 1.5 then
                return A.tell(p, "fizzle")
            end
        end
    end
    shut(if colour == "blue" then s.blue else s.orange)
    at.idx = core.portal_open(at.x, at.y, at.z, at.axis, at.sign, 0, 0.5, 1.0, if colour == "blue" then 1 else 2)
    if at.idx < 0 then return A.tell(p, "fizzle") end
    for _, c in at.cells do
        core.set_block(c[1], c[2], c[3], c[4])
        core.set_facing(c[1], c[2], c[3], at.face)
    end
    if colour == "blue" then s.blue = at else s.orange = at end
    rim(p, colour, at)
    local b, o = s.blue, s.orange
    if b and o then core.portal_link(b.idx, o.idx) else core.portal_link(at.idx, -1) end
    A.sound("portale", at.x, at.y, at.z)
end
-- Something small goes from one place to the next: through a pair of portals, if
-- one is in its way. Where it comes out, and which way it goes from there.
function A.through(x: number, y: number, z: number, nx: number, ny: number, nz: number): (number?, number, number, number, number, number)
    for _, s in A.players do
        local blue, orange = s.blue, s.orange
        if blue == nil or orange == nil then continue end
        for k = 1, 2 do
            local a: Portal, b: Portal = if k == 1 then blue else orange, if k == 1 then orange else blue
            local before = (if a.axis == 0 then z - a.z else x - a.x) * a.sign
            local after = (if a.axis == 0 then nz - a.z else nx - a.x) * a.sign
            if before <= 0 or after > 0.45 or before - after < 1e-6 then continue end
            local f = math.clamp((before - 0.45) / (before - after), 0, 1)
            local hx, hy, hz = x + (nx - x) * f, y + (ny - y) * f, z + (nz - z) * f
            local side = if a.axis == 0 then (hx - a.x) * a.sign else -(hz - a.z) * a.sign
            if math.abs(side) > 0.95 or math.abs(hy - a.y) > 1.3 then continue end
            local dx, dy, dz = nx - x, ny - y, nz - z
            local u = if a.axis == 0 then dx * a.sign else -dz * a.sign
            local w = if a.axis == 0 then dz * a.sign else dx * a.sign
            u, w = -u, -w
            local up = math.clamp(hy - a.y, -0.7, 0.7)
            side = math.clamp(-side, -0.4, 0.4)
            if b.axis == 0 then return b.x + side * b.sign, b.y + up, b.z + 0.5 * b.sign, u * b.sign, dy, w * b.sign end
            return b.x + 0.5 * b.sign, b.y + up, b.z - side * b.sign, w * b.sign, dy, -u * b.sign
        end
    end
    return nil, 0, 0, 0, 0, 0
end

-- ------------------------------------------------------------- what they say
A.words.sinistro = function(p)
    if core.held_item(p) == "lab:portal_gun" then shoot_portal(p, A.players[p], "blue") end
end
A.words.destro = function(p)
    if core.held_item(p) == "lab:portal_gun" then shoot_portal(p, A.players[p], "orange") end
end
A.words.fuoco = function(p, w)
    local s = A.players[p]
    s.firing, s.dry = w[2] == "1" and gun_of(p) ~= nil, false
end
A.words.torcia = function(p)
    local s = A.players[p]
    if core.held_item(p) ~= "lab:torch" or A.clock < s.torch then return end
    s.torch = A.clock + 2.2
    local x, y, z = core.player_pos(p)
    local dx, dy, dz = core.player_look(p)
    if x == nil or dx == nil then return end
    A.tell(0, "torcia", x, y + A.EYE, z, dx, dy, dz)
    for _, fn in A.torches do fn(p, x, y + A.EYE, z, dx, dy, dz) end
end
A.words.gelo = function(p)
    local s = A.players[p]
    if core.held_item(p) ~= "lab:frost" then return end
    if A.clock < s.frost then return A.tell(p, "attesa", s.frost - A.clock) end
    s.frost = A.clock + 5
    local x, y, z = core.player_pos(p)
    if x == nil then return end
    A.tell(0, "gelo", x, y, z)
    A.sound("gelo", x, y + 1, z)
    for _, fn in A.frosts do fn(p, x, y, z) end
end
-- The right button held down on something that takes time (dado.luau), and let go.
A.words.tiene = function(p: number, w: { string }) A.players[p].holding = if w[2] == "1" then A.clock else 0 end

core.event.on("core:net_message", function(ev)
    local p = ev.player :: number
    if A.players[p] == nil then return end
    local w = string.split(ev.text :: string, " ")
    local fn = A.words[w[1]]
    if fn then fn(p, w) end
end)

-- ------------------------------------------------------------------- the time
local function arrives(p: number)
    local s: P = { name = core.player_name(p), firing = false, next = 0, torch = 0, frost = 0, burnt = 0, shells = 16, bullets = 0, dry = false, hp = 20,
                   grace = A.clock + 2, holding = 0, driving = false, looking = 0, run = 0, hooked = 0, still = 0, coil = false }
    A.players[p] = s
    for q, o in A.players do
        if o.blue then rim(q, "blue", o.blue) end
        if o.orange then rim(q, "orange", o.orange) end
    end
    ammo(p, s)
    for _, fn in A.comes do fn(p) end
end
function A.step(dt: number)
    A.clock += dt
    local here: { [number]: boolean } = {}
    for _, p in core.players() do
        here[p] = true
        if A.players[p] == nil then arrives(p) end
        local s = A.players[p]
        local h = core.health(p)
        -- Whole again where it was nearly gone: back from dying, left alone a while.
        if h > s.hp + 9 then
            s.grace, s.hooked, s.firing = A.clock + 4, 0, false
            s.shells = math.max(s.shells, 12)
            ammo(p, s)
            for _, fn in A.comes do fn(p) end
        end
        s.hp = h
        if s.firing and A.clock >= s.next then fire(p, s) end
        local x, y, z = core.player_pos(p)
        if x and A.clock >= s.burnt and core.get_block(math.floor(x), math.floor(y + 0.4), math.floor(z)) == B.lava and core.bag_count(p, "keys:inferno") == 0 then
            s.burnt = A.clock + 0.5
            core.damage(p, 3)
        end
    end
    for p in A.players do
        if not here[p] then
            A.close(p)
            A.players[p] = nil
            for _, fn in A.goes do fn(p) end
        end
    end
    step_drops()
end
return A
