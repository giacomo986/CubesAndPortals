--!strict
-- What a player's machine draws of the bombs that are one world's own, over
-- the mod's own channel (the plays send them with S.tell; fx.luau has what
-- every meeting has):
--   toss x y z x2 y2 z2 secs high   a lit bomb through the air, `high` over the straight line between
--   drift x y z x2 y2 z2 secs       one that floats away, bobbing
--   bomb x y z lit                  one lying there: 1 lit, 2 not; 0 no more
--   spin x y z y2 secs              one falling for ever from y to y2, out of one portal into the other, faster and faster
--   geyser x y z secs               black oil out of the ground, and drops of it everywhere
--   petals x y z                    a burst of flowers, coming down slowly
--   suck x y z secs                 everything goes in, and it shuts to nothing
--   fog x y z secs                  a wet one: only smoke, a great deal of it
--   hush x y z                      a silent one: a ring along the ground, and nothing heard
--   splash x y z                    one far out at sea: a column of water
--   still                           whatever was in the air is no more
--   marble x y z secs               a small dark ball on the ground, with something in it
--   rope x y z id by long out reach a rope shot by that player's body through a ring there, `long` from it to the fists of
--                                   that creature, who comes by falling, `out` radians from under it, `reach` over his feet
--   rope_on id, rope_off id         he has it; he has let go; rope_none: no more of any
--   kart x y z, kart_lit, kart_go, kart_no   the kart with a bomb for a turbo: there, lit, off along the track, gone
--   grave x y z ax az               a dead one digs himself in there, `ax az` one block ahead of him
local function solid(x: number, y: number, z: number): boolean
    return core.node_solid(core.get_block(math.floor(x), math.floor(y), math.floor(z)))
end

-- A bit of something: it flies, falls, and lies where it lands.
type Bit = {
    x: number, y: number, z: number, dx: number, dy: number, dz: number,
    pull: number, drag: number, sway: number, side: number, flat: number, c: { number }, age: number, life: number, lies: boolean,
}
type Puff = { x: number, y: number, z: number, dx: number, dz: number, rise: number, size: number, r: number, g: number, b: number, a: number, age: number, life: number }
type Ring = { x: number, y: number, z: number, size: number, r: number, g: number, b: number, age: number, life: number }
type Fly = { from: { number }, to: { number }, high: number, bob: boolean, age: number, secs: number }
type Jet = { x: number, y: number, z: number, age: number, secs: number, due: number }

local MOST = 700
local clock = 0.0
local bits: { Bit } = {}
local puffs: { Puff } = {}
local rings: { Ring } = {}
local flies: { Fly } = {}
local jets: { Jet } = {}
local fogs: { Jet } = {}
local sucks: { Jet } = {}
local lying: { [string]: { number } } = {}       -- by its cell: x y z, lit or not
local spin: { x: number, y: number, z: number, y2: number, secs: number, age: number, at: number, fast: number }? = nil

type Rope = {
    x: number, y: number, z: number, id: number, by: number, long: number, out: number, reach: number,
    age: number, on: number?, off: number?,          -- seconds since it was shot, taken, let go
    at: number,                                       -- how far out its end hangs, while nobody has it
    ex: number, ey: number, ez: number,               -- and where that was in the last picture
}
local ropes: { Rope } = {}
-- A dead one digging his own hole again (cimitero.luau, whose times these are): the hole, and the earth out of it in a heap
-- behind him, that ends up over him. ax az: ahead of him, one long.
type Grave = { x: number, y: number, z: number, ax: number, az: number, age: number, done: number }
local graves: { Grave } = {}
local LUMPS: { { number } } = {}                      -- of the heap: across, along, side, high, shade
for i = 0, 25 do
    local a, r = i * 2.4, math.sqrt((i + 0.5) / 26)
    table.insert(LUMPS, { math.cos(a) * r * 0.52, math.sin(a) * r * 0.98, 0.26 + (i * 7 % 5) * 0.035, 0.34 * (1 - r * r) + 0.07 + (i * 3 % 4) * 0.02, (i * 5 % 7) * 4 })
end
local FLIES, FALLS, BACK = 0.22, 0.3, 0.55            -- seconds: from the gun to the ring; from there to its whole length; and home
local marble: { number }? = nil                 -- x y z, seconds left
type Kart = { x: number, y: number, z: number, yaw: number, lit: boolean, on: number, going: boolean, at: number, speed: number }
local kart: Kart? = nil
-- Its way out of the bay and off along the track, nose first, as a car goes; its model's wheels turn and roll with it (the
-- clip "via", by the metres it has gone): tools/make_kart_via.py makes the two together.
local VIA = require("./kart_via")
local function along(k: Kart)
    local i = math.min(k.at // VIA.step, #VIA.way - 2)
    local a, b = VIA.way[i + 1], VIA.way[i + 2]
    local f = math.clamp((k.at - i * VIA.step) / math.min(VIA.step, VIA.long - i * VIA.step), 0, 1)
    k.x, k.z, k.yaw = a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f
end

local function between(a: number, b: number): number return a + math.random() * (b - a) end
local function bit(b: Bit) if #bits < MOST then table.insert(bits, b) end end
local function puff(x: number, y: number, z: number, wide: number, rise: number, size: number, life: number, r: number, g: number, b: number, a: number)
    if #puffs > 260 then return end
    table.insert(puffs, { x = x, y = y, z = z, dx = between(-wide, wide), dz = between(-wide, wide), rise = rise * between(0.7, 1.3),
        size = size * between(0.7, 1.3), r = r, g = g, b = b, a = a, age = 0, life = life * between(0.7, 1.3) })
end
local function key(x: number, z: number): string return `{math.floor(x)} {math.floor(z)}` end

local PETALS = { { 236, 74, 82 }, { 250, 206, 74 }, { 250, 250, 246 }, { 240, 138, 190 }, { 118, 156, 246 }, { 104, 178, 84 } }
local OIL = { { 18, 15, 20 }, { 30, 25, 30 }, { 44, 36, 34 } }

local DOES: { [string]: ({ number }) -> () } = {
    toss = function(n) table.insert(flies, { from = { n[1], n[2], n[3] }, to = { n[4], n[5], n[6] }, secs = n[7], high = n[8], bob = false, age = 0 }) end,
    drift = function(n) table.insert(flies, { from = { n[1], n[2], n[3] }, to = { n[4], n[5], n[6] }, secs = n[7], high = 0, bob = true, age = 0 }) end,
    bomb = function(n) lying[key(n[1], n[3])] = if n[4] > 0 then { n[1], n[2], n[3], n[4] } else nil end,
    spin = function(n)
        spin = if n[5] > 0 then { x = n[1], y = n[2], z = n[3], y2 = n[4], secs = n[5], age = 0, at = 0, fast = 9 } else nil
    end,
    geyser = function(n) table.insert(jets, { x = n[1], y = n[2], z = n[3], secs = n[4], age = 0, due = 0 }) end,
    fog = function(n) table.insert(fogs, { x = n[1], y = n[2], z = n[3], secs = n[4], age = 0, due = 0 }) end,
    suck = function(n) table.insert(sucks, { x = n[1], y = n[2], z = n[3], secs = n[4], age = 0, due = 0 }) end,
    petals = function(n)
        table.insert(rings, { x = n[1], y = n[2], z = n[3], size = 9, r = 255, g = 214, b = 236, age = 0, life = 1.2 })
        for _ = 1, 380 do
            local a, out = math.random() * 2 * math.pi, between(1.5, 11)
            bit({ x = n[1], y = n[2], z = n[3], dx = math.cos(a) * out, dy = between(7, 15), dz = math.sin(a) * out, pull = 9, drag = 1.1,
                sway = math.random() * 6, side = between(0.07, 0.17), flat = 0, c = PETALS[math.random(#PETALS)], age = 0, life = between(16, 26), lies = true })
        end
    end,
    still = function(_) table.clear(flies) end,
    marble = function(n) marble = { n[1], n[2], n[3], n[4] } end,
    rope = function(n)
        table.insert(ropes, { x = n[1], y = n[2], z = n[3], id = n[4], by = n[5], long = n[6], out = n[7], reach = n[8],
            age = 0, at = 0, ex = n[1], ey = n[2], ez = n[3] })
    end,
    rope_on = function(n) for _, r in ropes do if r.id == n[1] then r.on = r.on or 0 end end end,
    rope_off = function(n) for _, r in ropes do if r.id == n[1] then r.off = r.off or 0 end end end,
    rope_none = function(_) table.clear(ropes) end,
    grave = function(n)
        local far = math.max(math.sqrt(n[4] * n[4] + n[5] * n[5]), 0.01)
        table.insert(graves, { x = n[1], y = n[2], z = n[3], ax = n[4] / far, az = n[5] / far, age = 0, done = 0 })
    end,
    kart = function(n) kart = kart or { x = n[1], y = n[2], z = n[3], yaw = VIA.way[1][3], lit = false, on = 0, going = false, at = 0, speed = 0 } end,
    kart_lit = function(_) if kart then kart.lit = true end end,
    kart_go = function(_) if kart then kart.going = true end end,
    kart_no = function(_) kart = nil end,
    hush = function(n)
        for k = 0, 2 do
            table.insert(rings, { x = n[1], y = n[2] + 0.08, z = n[3], size = 13 - k * 3, r = 150, g = 190, b = 255, age = -k * 0.35, life = 2.4 })
        end
    end,
    splash = function(n)
        for _ = 1, 150 do
            local a, out = math.random() * 2 * math.pi, between(0.3, 4)
            local w = math.random(60)
            bit({ x = n[1], y = n[2], z = n[3], dx = math.cos(a) * out, dy = between(6, 17), dz = math.sin(a) * out, pull = 11, drag = 0.1,
                sway = 0, side = between(0.12, 0.42), flat = 0, c = { 150 + w, 185 + w, 195 + w }, age = 0, life = 3.4, lies = false })
        end
        for _ = 1, 26 do puff(n[1], n[2] + between(0, 4), n[3], 1.6, 1.4, 1.5, 2.2, 214, 228, 232, 150) end
    end,
}
-- Its earth: eight handfuls out between his knees, and at the end the heap pulled over and patted.
local function digging(g: Grave, dt: number)
    g.age += dt
    while g.done < 8 and g.age > 0.5 + g.done * 0.4 + 0.16 do
        g.done += 1
        local side = if g.done % 2 == 0 then -1 else 1
        for _ = 1, 16 do
            local out, w = between(1.4, 3.6), math.random(26)
            local over = side * between(-0.2, 0.9)
            bit({ x = g.x + g.ax * 0.35 + between(-0.15, 0.15), y = g.y + 0.08, z = g.z + g.az * 0.35 + between(-0.15, 0.15),
                dx = -g.ax * out - g.az * over, dy = between(2.0, 4.2), dz = -g.az * out + g.ax * over, pull = 11, drag = 0.2,
                sway = 0, side = between(0.06, 0.17), flat = 0, c = { 74 + w, 52 + w * 0.8, 36 + w * 0.6 }, age = 0, life = between(1.6, 3), lies = true })
        end
        puff(g.x - g.ax * 0.4, g.y + 0.25, g.z - g.az * 0.4, 0.5, 0.4, 0.3, 0.9, 118, 88, 64, 120)
    end
    if g.done < 11 and g.done >= 8 and g.age > ({ 4.6, 5.2, 5.4 })[g.done - 7] then
        g.done += 1
        for _ = 1, 3 do puff(g.x, g.y + 0.3, g.z, 0.6, 0.3, 0.3, 0.9, 118, 88, 64, 130) end
    end
end
local function heaped(g: Grave)
    local fade = math.clamp((34 - g.age) / 3, 0, 1)                   -- it settles
    local grown = math.clamp((g.age - 0.7) / 3.2, 0, 1)
    if grown <= 0 or fade <= 0 then return end
    -- The hole, dark, until it is filled in.
    local over = math.clamp((g.age - 4.3) / 0.9, 0, 1)
    over = over * over * (3 - 2 * over)
    if over < 1 then
        for i = -3, 3 do
            local along = i * 0.24 * grown
            local wide = 0.92 * math.sqrt(1 - (i / 4.2) ^ 2) * math.min(grown * 1.6, 1)
            core.render.box(g.x + g.ax * along, g.y + 0.012, g.z + g.az * along, wide, 0.02, wide, 22, 15, 14, 255)
        end
    end
    -- The heap: a small one behind him, then a long low one where he lies. A pat makes it lower.
    local pat = if g.age > 5.2 then 0.8 else 1
    for i, l in LUMPS do
        if i / #LUMPS > grown then break end
        local across, along = l[1], l[2] * (0.45 + 0.55 * over) - 1.25 * (1 - over)
        local high = l[4] * (if over < 1 then 1.25 - 0.25 * over else 1) * pat * fade
        core.render.box(g.x + g.ax * along - g.az * across, g.y + high / 2, g.z + g.az * along + g.ax * across, l[3], high, l[3], 70 + l[5], 49 + l[5] * 0.8 // 1, 35 + l[5] * 0.6 // 1, 255)
    end
end
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text, "\t")
    local does = DOES[w[1]]
    if not does then return end
    local n = {}
    for i = 2, 9 do n[i - 1] = tonumber(w[i]) or 0 end
    does(n)
end)

core.event.on("core:tick", function(ev)
    local dt = ev.dt :: number
    clock += dt
    for i = #graves, 1, -1 do
        digging(graves[i], dt)
        if graves[i].age > 34 then table.remove(graves, i) end
    end
    for i = #flies, 1, -1 do
        flies[i].age += dt
        if flies[i].age >= flies[i].secs then table.remove(flies, i) end
    end
    for i = #rings, 1, -1 do
        rings[i].age += dt
        if rings[i].age >= rings[i].life then table.remove(rings, i) end
    end
    for i = #jets, 1, -1 do
        local j = jets[i]
        j.age += dt
        j.due += dt * 110
        while j.due >= 1 do
            j.due -= 1
            local a, out, up = math.random() * 2 * math.pi, between(0.2, 3.4), math.min(1, j.age * 1.6) * math.min(1, (j.secs - j.age) * 1.2 + 0.15)
            bit({ x = j.x + between(-0.25, 0.25), y = j.y + 0.2, z = j.z + between(-0.25, 0.25), dx = math.cos(a) * out, dy = between(9, 15.5) * up, dz = math.sin(a) * out,
                pull = 12, drag = 0.05, sway = 0, side = between(0.1, 0.34), flat = 0, c = OIL[math.random(#OIL)], age = 0, life = between(9, 16), lies = true })
        end
        if j.age >= j.secs then table.remove(jets, i) end
    end
    for i = #fogs, 1, -1 do
        local j = fogs[i]
        j.age += dt
        j.due += dt * 16
        while j.due >= 1 do
            j.due -= 1
            local w = math.random(46)
            puff(j.x, j.y, j.z, 0.9, 0.55, 0.55, 5, 150 + w, 152 + w, 156 + w, 210)
        end
        if j.age >= j.secs then table.remove(fogs, i) end
    end
    for i = #sucks, 1, -1 do
        sucks[i].age += dt
        if sucks[i].age >= sucks[i].secs + 0.5 then table.remove(sucks, i) end
    end
    for i = #puffs, 1, -1 do
        local p = puffs[i]
        p.age += dt
        p.x, p.y, p.z = p.x + p.dx * dt, p.y + p.rise * dt, p.z + p.dz * dt
        if p.age >= p.life then table.remove(puffs, i) end
    end
    for i = #bits, 1, -1 do
        local b = bits[i]
        b.age += dt
        if b.flat == 0 then
            local keep = math.exp(-b.drag * dt)
            b.dx, b.dz = b.dx * keep, b.dz * keep
            b.dy = b.dy * keep - b.pull * dt
            if b.sway > 0 then            -- a petal does not fall, it wanders down
                b.dy = math.max(b.dy, -1.1)
                b.dx += math.cos(clock * 2 + b.sway) * dt * 1.4
                b.dz += math.sin(clock * 1.7 + b.sway) * dt * 1.4
            end
            local x, y, z = b.x + b.dx * dt, b.y + b.dy * dt, b.z + b.dz * dt
            if b.lies and b.dy < 0 and solid(x, y, z) then
                b.flat, b.y = 1, math.floor(y) + 1
            else
                b.x, b.y, b.z = x, y, z
            end
        end
        if b.age >= b.life then table.remove(bits, i) end
    end
    for i = #ropes, 1, -1 do
        local r = ropes[i]
        if r.age < FLIES and r.age + dt >= FLIES then
            for _ = 1, 14 do                          -- iron on iron
                local a, out = math.random() * 2 * math.pi, between(0.6, 2.6)
                bit({ x = r.x, y = r.y - 0.1, z = r.z, dx = math.cos(a) * out, dy = between(-1, 2), dz = math.sin(a) * out, pull = 12, drag = 0.6,
                    sway = 0, side = 0.05, flat = 0, c = { 255, 214, 120 }, age = 0, life = between(0.25, 0.5), lies = false })
            end
        end
        r.age += dt
        if r.on then r.on += dt end
        if r.off then r.off += dt end
        if not r.on then
            -- Its end goes out to meet him as he comes down to it, and hangs there swaying in the meantime.
            local want = 0.14 * math.sin(r.age * 3.1)
            local bx, by = core.mob_pos(r.id)
            local over = if bx then by - (r.y - r.long * math.cos(r.out) - r.reach) else 99
            if over > -0.8 and over < 9 then want = r.out * math.min(1, (9 - over) / 6) end
            r.at += (want - r.at) * math.min(1, dt * 9)
        end
        if (r.off or 0) > BACK or r.age > 60 then table.remove(ropes, i) end
    end
    local m = marble
    if m then
        m[4] -= dt
        if m[4] <= 0 then marble = nil end
    end
    local k = kart
    if k then
        k.on = math.min(k.on + dt * 3, 1)
        if k.going then
            -- Round the two bends, and then the bomb pushes in earnest (pista.luau has the same seconds).
            k.speed = math.min(k.speed + (if k.at < VIA.bends[4] then 6 else 20) * dt, 30)
            k.at += k.speed * dt
            along(k)
            local bx, bz = math.sin(k.yaw), math.cos(k.yaw)              -- behind it
            if math.random() < 0.6 then puff(k.x + bx * 1.2, k.y + 0.6, k.z + bz * 1.2, 0.25, 0.4, 0.16, 0.8, 90, 88, 92, 130) end
            -- Rubber, off the back wheels, where it turns.
            if k.at > VIA.bends[1] and k.at < VIA.bends[2] or k.at > VIA.bends[3] and k.at < VIA.bends[4] then
                for side = -1, 1, 2 do puff(k.x + bx * 0.66 + bz * 0.72 * side, k.y + 0.12, k.z + bz * 0.66 - bx * 0.72 * side, 0.2, 0.25, 0.12, 0.7, 205, 205, 210, 110) end
            end
            if k.at >= VIA.long then kart = nil end
        end
    end
    local s = spin
    if s then
        s.age += dt
        s.fast = math.min(s.fast + 7 * dt, 46)
        s.at = (s.at + s.fast * dt) % math.max(s.y - s.y2, 1)
        if s.age > s.secs then spin = nil end
    end
end)

local bomb_model: number? = nil
local kart_model = 0
local function bomb(x: number, y: number, z: number, yaw: number, pitch: number, roll: number, lit: boolean)
    local id = bomb_model or core.model_id("miccia:bomba_held")
    bomb_model = id
    if id ~= 0 then core.render.model(id, x, y, z, yaw, 1, pitch, roll) end
    if lit then
        core.render.fx("sparks", x, y + 0.34, z, 0.2, 255, 200, 90, 255, clock * 4 % 1)
        core.render.fx("glow", x, y + 0.34, z, 0.26 + 0.06 * math.sin(clock * 23), 255, 170, 60, 230, 0)
    end
end
-- A thick one, of three strands: small boxes from one place to another, `sag` nodes down in the middle. From a gun
-- (`gun`) it begins thin: as thick, before one's eyes it would hide what hangs from it.
local STRANDS = { { 214, 104, 26 }, { 246, 146, 52 }, { 255, 196, 112 } }
local function strung(x: number, y: number, z: number, x2: number, y2: number, z2: number, sag: number, from: number, gun: boolean?)
    local dx, dy, dz = x2 - x, y2 - y, z2 - z
    local long = math.max(math.sqrt(dx * dx + dy * dy + dz * dz), 0.01)
    local at, i = 0.0, from
    for _ = 1, 400 do
        local k = math.min(at / long, 1)
        local c = STRANDS[i // 2 % 3 + 1]
        local thick = if gun then math.clamp(at / 45, 0.02, 0.1) else 0.1
        core.render.box(x + dx * k, y + dy * k - sag * 4 * k * (1 - k), z + dz * k, thick, thick, thick, c[1], c[2], c[3], 255)
        if k == 1 then break end
        at += thick * 0.85
        i += 1
    end
end
-- Where the gun that shot it is: in another's hand; or in one's own, before one's eyes.
local function gun(by: number): (number?, number, number)
    local x, y, z = core.body_spot(by, 0.25, 1.2, 0.6)
    if x == nil or by == 0 then x, y, z = core.body_spot(0, 0.25, 1.2, 0.6) end
    if x then return x, y, z end
    local px, py, pz = core.player_pos(1)
    local dx, dy, dz = core.player_look(1)
    if px == nil or dx == nil then return nil, 0, 0 end
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    local rx, rz = -dz / flat, dx / flat
    local ux, uy, uz = -dx * dy / flat, flat, -dz * dy / flat
    return px + dx * 0.7 + rx * 0.285 - ux * 0.285, py + 1.62 + dy * 0.7 - uy * 0.285, pz + dz * 0.7 + rz * 0.285 - uz * 0.285
end
local function drawn(r: Rope)
    local gx, gy, gz = gun(r.by)
    if gx == nil then return end
    if r.age < FLIES then                             -- on its way to the ring
        local k = r.age / FLIES
        local x, y, z = gx + (r.x - gx) * k, gy + (r.y - gy) * k, gz + (r.z - gz) * k
        strung(gx, gy, gz, x, y, z, 0.1, 0, true)
        core.render.box(x, y, z, 0.24, 0.24, 0.24, 70, 78, 88, 255)
        return
    end
    local off = r.off
    if off then                                       -- and back into the gun, out of the ring first
        local k = off / BACK
        if k < 0.5 then
            local u = k * 2
            strung(gx, gy, gz, r.x, r.y - 0.12, r.z, 0.25, 0, true)
            strung(r.x, r.y - 0.12, r.z, r.ex + (r.x - r.ex) * u, r.ey + (r.y - 0.12 - r.ey) * u, r.ez + (r.z - r.ez) * u, 0, 0)
        elseif k < 1 then
            local u = 2 - k * 2
            strung(gx, gy, gz, gx + (r.x - gx) * u, gy + (r.y - gy) * u, gz + (r.z - gz) * u, 0.4 * u, 0, true)
        end
        return
    end
    core.render.box(r.x, r.y - 0.04, r.z, 0.4, 0.08, 0.4, 54, 60, 70, 255)      -- what it goes through
    core.render.box(r.x, r.y - 0.14, r.z, 0.22, 0.16, 0.22, 86, 94, 106, 255)
    local on = r.on
    local pays = math.min((r.age - FLIES) / FALLS, 1)
    local x, y, z = r.x, r.y - r.long * pays * math.cos(r.at), r.z + r.long * pays * math.sin(r.at)
    if on then
        local hx, hy, hz = core.mob_hand(r.id)
        if hx == nil then hx, hy, hz = core.body_spot(r.id, 0, r.reach, 0) end
        if hx then
            local k = math.min(on / 0.1, 1)
            x, y, z = x + (hx - x) * k, y + (hy - y) * k, z + (hz - z) * k
        else
            x, y, z = r.ex, r.ey, r.ez
        end
    end
    r.ex, r.ey, r.ez = x, y, z
    strung(gx, gy, gz, r.x, r.y - 0.12, r.z, if on then 0.06 else 0.4, 0, true)
    strung(r.x, r.y - 0.12, r.z, x, y, z, if on then 0 else 0.25, 0)
    -- What is left of it under his fists, and the knot at its end.
    local under = 0.32 * pays
    strung(x, y, z, x, y - under, z, 0, 1)
    core.render.box(x, y - under, z, 0.16, 0.16, 0.16, STRANDS[1][1], STRANDS[1][2], STRANDS[1][3], 255)
end
core.render.pass("miccia:botti", 41, function()
    for _, f in flies do
        local k = math.min(f.age / f.secs, 1)
        local x, z = f.from[1] + (f.to[1] - f.from[1]) * k, f.from[3] + (f.to[3] - f.from[3]) * k
        local y = f.from[2] + (f.to[2] - f.from[2]) * k + f.high * 4 * k * (1 - k)
        if f.bob then bomb(x, y + math.sin(f.age * 2.3) * 0.1, z, f.age * 0.4, math.sin(f.age * 1.9) * 0.3, math.cos(f.age * 1.4) * 0.3, true)
        else bomb(x, y, z, f.age * 5, 0, f.age * 8, true) end
    end
    for _, l in lying do bomb(l[1], l[2], l[3], 0.6, 0, 0, l[4] == 1) end
    local s = spin
    if s then
        local y = s.y - s.at
        bomb(s.x, y, s.z, s.age * 3, s.age * 5, 0, true)
        core.render.fx("streak", s.x, y + 0.4, s.z, 0.1, 255, 190, 90, 190, 0.2, s.x, math.min(y + 0.4 + s.fast * 0.07, s.y), s.z)
    end
    for _, r in ropes do drawn(r) end
    local m = marble
    if m then
        local shake = if math.sin(clock * 2.1) > 0.6 then math.sin(clock * 41) * 0.03 else 0
        core.render.box(m[1] + shake, m[2], m[3], 0.2, 0.2, 0.2, 26, 14, 44, 255)
        core.render.box(m[1] + shake, m[2], m[3], 0.24, 0.14, 0.14, 60, 30, 96, 255)
        core.render.fx("glow", m[1], m[2], m[3], 0.5 + 0.08 * math.sin(clock * 5), 150, 90, 240, 170, 0)
    end
    local k = kart
    if k then
        if kart_model == 0 then kart_model = core.model_id("track_core:kart_via") or 0 end
        local shake = if k.lit and not k.going then math.sin(clock * 47) * 0.02 else 0
        if kart_model ~= 0 then core.render.model(kart_model, k.x + shake, k.y, k.z, k.yaw, k.on, 0, 0, 0, 1, 0, "via", k.at / 10) end
        bomb(k.x + math.sin(k.yaw) * 0.8, k.y + 0.62 + shake, k.z + math.cos(k.yaw) * 0.8, k.yaw, 0, 0, k.lit)
    end
    for _, j in jets do      -- the middle of it, whole
        local up = math.min(1, j.age * 1.6) * math.min(1, math.max(0, (j.secs - j.age) * 1.2))
        for k = 0, 9 do
            local high, wide = 6.4 * up * (k + 0.5) / 10, 0.62 - k * 0.035
            local shake = math.sin(clock * 21 + k * 1.7) * 0.05
            core.render.box(j.x + shake, j.y + high, j.z - shake, wide, 6.4 * up / 10 + 0.05, wide, 20, 17, 22, 255)
        end
    end
    for _, j in sucks do
        local k = math.min(j.age / j.secs, 1)
        if j.age <= j.secs then
            local size = 0.35 + 0.9 * k
            core.render.fx("glow", j.x, j.y, j.z, size * 3.4, 120, 70, 220, 200, 0)
            core.render.box(j.x, j.y, j.z, size * 0.7, size * 0.7, size * 0.7, 6, 4, 12, 255)
            for n = 1, 14 do     -- what goes in, from all round
                local in_ = 1 - (j.age * 1.7 + n * 0.071) % 1
                local a, b = n * 2.4 + j.age, n * 1.3
                local far = 9 * in_
                local x, y, z = j.x + math.cos(a) * math.cos(b) * far, j.y + math.abs(math.sin(b)) * far * 0.7, j.z + math.sin(a) * math.cos(b) * far
                core.render.fx("streak", x, y, z, 0.07, 190, 150, 255, math.floor(220 * (1 - in_)), 0.2, x + (j.x - x) * 0.2, y + (j.y - y) * 0.2, z + (j.z - z) * 0.2)
            end
        else
            local q = (j.age - j.secs) / 0.5
            core.render.fx("ring", j.x, j.y - 0.6, j.z, 5, 170, 120, 255, 255, q)
            core.render.fx("glow", j.x, j.y, j.z, 2.4 * (1 - q), 230, 210, 255, 255, q)
        end
    end
    for _, g in graves do heaped(g) end
    for _, r in rings do
        if r.age > 0 then core.render.fx("ring", r.x, r.y, r.z, r.size, r.r, r.g, r.b, 255, r.age / r.life) end
    end
    for _, b in bits do
        local fade = math.clamp((b.life - b.age) / 1.5, 0, 1)
        local high = if b.flat == 1 then b.side * 0.2 else b.side * (if b.sway > 0 then 0.35 else 1)
        core.render.box(b.x, b.y + high / 2, b.z, b.side, high, b.side, b.c[1], b.c[2], b.c[3], math.floor(255 * fade))
    end
    for _, p in puffs do
        local k = p.age / p.life
        core.render.fx("smoke", p.x, p.y, p.z, p.size * (1 + k * 2), p.r, p.g, p.b, p.a, k)
    end
end)
return nil
