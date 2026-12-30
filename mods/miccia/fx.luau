--!strict
-- What a player's machine draws of a meeting (scena.luau), over the mod's own channel:
--   rift_open id x y z size, rift_close id   the way they come and go by
--   puff x y z        the smoke they come out in
--   portal x y z      somebody gone into a rift
--   fuse id           the bomb in that creature's hand is lit; 0: no more
--   boom x y z        it goes off
--   wick x y z        the cake's wick is lit (the cake is the block at x, y, z)
--   splat x y z       and the cake goes everywhere
--   far x y z         one of theirs going off a long way away
--   lamp x y z on     the light of Bruno's gadget (1; 3 wide open) or of a house (2), in a dark place; 0: no more
local OPENING, CLOSING = 0.7, 0.8   -- seconds: the shader's t goes 0..0.5 and 0.5..1 in them
local LONGEST = 30                  -- seconds a rift stays if its close never comes
local R, G, B = 110, 200, 255       -- Bruno's portals: his colour

type Rift = { x: number, y: number, z: number, size: number, age: number, shut: number? }
type Flash = { x: number, y: number, z: number, kind: string, size: number, age: number, life: number }
type Puff = { x: number, y: number, z: number, dx: number, dz: number, rise: number, size: number, grey: number, age: number, life: number }
type Mote = { rift: Rift, turn: number, spin: number, far: number, up: number, age: number, life: number }
-- A bit of cake: it flies, falls, and stays where it lands.
type Crumb = { x: number, y: number, z: number, dx: number, dy: number, dz: number, side: number, floor: number, flat: number, c: { number }, age: number }

local clock = 0.0
local rifts: { [number]: Rift } = {}
local flashes: { Flash } = {}
local puffs: { Puff } = {}
local motes: { Mote } = {}
local crumbs: { Crumb } = {}
local fuse = 0                      -- whose bomb is lit
local fused = 0.0
local wick: { number }? = nil
local KEEP = 90                     -- seconds the crumbs lie there
local lamp_out = false
local lamp: { number }? = nil       -- x y z, and how bright it is by now
local lamp_on, LAMP = 0, 7          -- which it is; core.mist_light's slot
local GLOW = { { 10, 0.85, 0.72, 0.72 }, { 8, 0.75, 0.56, 0.36 }, { 14, 1.5, 1.28, 1.2 } }   -- how far, and its colour

local CAKE = { { 250, 204, 76 }, { 250, 204, 76 }, { 255, 242, 204 }, { 178, 112, 51 }, { 219, 158, 41 } }

local function flash(x: number, y: number, z: number, kind: string, size: number, life: number)
    table.insert(flashes, { x = x, y = y, z = z, kind = kind, size = size, age = 0, life = life })
end
local function smoke(x: number, y: number, z: number, n: number, spread: number, grey: number)
    for _ = 1, n do
        table.insert(puffs, {
            x = x + (math.random() - 0.5) * 0.3, y = y + (math.random() - 0.5) * 0.3, z = z + (math.random() - 0.5) * 0.3,
            dx = (math.random() - 0.5) * spread, dz = (math.random() - 0.5) * spread, rise = 0.3 + math.random() * 0.5,
            size = 0.2 + math.random() * 0.2, grey = grey + math.random(60), age = 0, life = 1.2 + math.random(),
        })
    end
end

local DOES: { [string]: (number, number, number, number, number) -> () } = {
    rift_open = function(id, x, y, z, size) rifts[id] = { x = x, y = y, z = z, size = size, age = 0 } end,
    rift_close = function(id)
        local r = rifts[id]
        if r and r.shut == nil then r.shut = 0 end
    end,
    puff = function(x, y, z)
        flash(x, y, z, "puff", 0.9, 0.35)
        smoke(x, y, z, 22, 1.2, 45)
    end,
    portal = function(x, y, z) flash(x, y, z, "portal", 1, 0.6) end,
    fuse = function(id) fuse, fused = id, clock end,
    boom = function(x, y, z)
        flash(x, y, z, "puff", 1.5, 0.45)
        flash(x, y - 0.6, z, "boom", 1.9, 0.5)
        smoke(x, y, z, 38, 1.5, 40)
    end,
    far = function(x, y, z)
        flash(x, y + 2, z, "puff", 5, 0.8)
        for _ = 1, 16 do
            table.insert(puffs, { x = x + (math.random() - 0.5) * 3, y = y + 1 + math.random() * 2, z = z + (math.random() - 0.5) * 3,
                dx = (math.random() - 0.5) * 0.8, dz = (math.random() - 0.5) * 0.8, rise = 0.8 + math.random() * 0.8,
                size = 0.9 + math.random() * 0.8, grey = 60 + math.random(50), age = 0, life = 4 + math.random() * 3 })
        end
    end,
    lamp = function(x, y, z, on)
        if on > 0 or lamp == nil then lamp_on = on end
        lamp_out = on == 0
        if on > 0 then lamp = { x, y, z, if lamp then lamp[4] else 0 } end
    end,
    wick = function(x, y, z) wick = { x, y, z } end,
    splat = function(x, y, z)
        wick = nil
        flash(x, y, z, "puff", 1.0, 0.4)
        smoke(x, y, z, 14, 1.2, 150)
        for _ = 1, 130 do
            local a, out = math.random() * 2 * math.pi, 0.6 + math.random() * 3.2
            table.insert(crumbs, { x = x, y = y, z = z, dx = math.cos(a) * out, dy = 1.5 + math.random() * 3.6, dz = math.sin(a) * out,
                side = 0.03 + math.random() ^ 2 * 0.09, floor = y - 1, flat = 0, c = CAKE[math.random(#CAKE)], age = 0 })
        end
    end,
}
core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text, "\t")
    local does = DOES[w[1]]
    if does then does(tonumber(w[2]) or 0, tonumber(w[3]) or 0, tonumber(w[4]) or 0, tonumber(w[5]) or 0, tonumber(w[6]) or 0) end
end)

local function solid(x: number, y: number, z: number): boolean
    return core.node_solid(core.get_block(math.floor(x), math.floor(y), math.floor(z)))
end
core.event.on("core:tick", function(ev)
    local dt = ev.dt :: number
    clock += dt
    local l = lamp
    if l then
        l[4] = math.clamp(l[4] + (if lamp_out then -dt else dt) / 0.8, 0, 1)
        local g = GLOW[lamp_on] or GLOW[1]
        core.mist_light(LAMP, l[1], l[2], l[3], g[1] * l[4], g[2] * l[4], g[3] * l[4], g[4] * l[4])
        if l[4] == 0 then lamp = nil end
    end
    for i = #puffs, 1, -1 do
        local p = puffs[i]
        p.age += dt
        p.x, p.y, p.z = p.x + p.dx * dt, p.y + p.rise * dt, p.z + p.dz * dt
        if p.age >= p.life then table.remove(puffs, i) end
    end
    for i = #flashes, 1, -1 do
        flashes[i].age += dt
        if flashes[i].age >= flashes[i].life then table.remove(flashes, i) end
    end
    for i = #crumbs, 1, -1 do
        local c = crumbs[i]
        c.age += dt
        if c.flat == 0 then
            c.dy -= 11 * dt
            local x, y, z = c.x + c.dx * dt, c.y + c.dy * dt, c.z + c.dz * dt
            if solid(x, c.y, z) then
                c.flat, c.dx, c.dz = 2, 0, 0      -- stuck on a wall: it does glue, a little
            elseif c.dy < 0 and solid(x, y, z) then
                c.flat, c.y = 1, math.floor(y) + 1
            else
                c.x, c.y, c.z = x, y, z
            end
        elseif c.flat == 2 and c.y > c.floor + 0.05 then
            c.y -= 0.05 * dt
        end
        if c.age > KEEP or c.y < c.floor - 4 then table.remove(crumbs, i) end
    end
    for id, r in rifts do
        local was = r.age
        r.age += dt
        if r.shut then r.shut += dt elseif r.age > LONGEST then r.shut = 0 end
        if was < OPENING * 0.75 and r.age >= OPENING * 0.75 then
            flash(r.x, r.y - r.size + 0.05, r.z, "open", r.size * 2.6, 0.9)
        end
        if r.shut and r.shut - dt < CLOSING * 0.9 and r.shut >= CLOSING * 0.9 then
            flash(r.x, r.y - r.size + 0.05, r.z, "shut", r.size * 1.8, 0.7)
        end
        if r.shut and r.shut >= CLOSING then
            rifts[id] = nil
        elseif r.shut == nil and r.age > OPENING * 0.5 and math.random() < dt * 30 then
            table.insert(motes, {
                rift = r, turn = math.random() * math.pi * 2, spin = (if math.random() < 0.5 then -1 else 1) * (1.5 + math.random() * 2),
                far = r.size * (1.4 + math.random() * 1.4), up = (math.random() - 0.5) * r.size * 1.6, age = 0, life = 0.9 + math.random() * 0.7,
            })
        end
    end
    for i = #motes, 1, -1 do
        local m = motes[i]
        m.age += dt
        m.turn += m.spin * dt * (1 + m.age / m.life * 3)
        if m.age >= m.life or m.rift.shut then table.remove(motes, i) end
    end
end)

local HAND = { 0.27, 0.74, 0.26 }          -- where Pepe's bomb has its wick
local function lit(x: number, y: number, z: number, size: number)
    core.render.fx("sparks", x, y, z, 0.2 * size, 255, 200, 90, 255, clock * 4 % 1)
    core.render.fx("glow", x, y, z, (0.24 + 0.06 * math.sin(clock * 23)) * size, 255, 170, 60, 230, 0)
end
core.render.pass("miccia:fx", 40, function()
    for _, r in rifts do
        local open = if r.shut then 1 - math.min(r.shut / CLOSING, 1) else math.min(r.age / OPENING, 1)
        core.render.fx("glow", r.x, r.y, r.z, r.size * 2.2, R, G, B, math.floor(110 * open), 0)
        core.render.fx("rift", r.x, r.y, r.z, r.size, R, G, B, 255, if r.shut then 1 - 0.5 * open else 0.5 * open)
        core.render.fx("glow", r.x, r.y, r.z, r.size * 0.7, 200, 170, 255, math.floor(70 * open), 0)
    end
    for _, m in motes do
        local k = m.age / m.life
        local far = m.far * (1 - k) ^ 1.6
        core.render.fx("glow", m.rift.x + math.cos(m.turn) * far, m.rift.y + m.up * (1 - k), m.rift.z + math.sin(m.turn) * far,
            0.05 + 0.07 * (1 - k), 170, 225, 255, math.floor(255 * math.min(k * 4, 1)), 0)
    end
    for _, f in flashes do
        local k = f.age / f.life
        if f.kind == "portal" then   -- a burst, and a streak up
            core.render.fx("glow", f.x, f.y, f.z, 1.1, 170, 225, 255, 255, k)
            core.render.fx("sparks", f.x, f.y, f.z, 0.9, R, G, B, 255, k)
            core.render.fx("streak", f.x, f.y - 0.9, f.z, 0.12, 220, 240, 255, 255, k, f.x, f.y + 1.6, f.z)
        elseif f.kind == "open" then
            core.render.fx("ring", f.x, f.y, f.z, f.size, R, G, B, 255, k)
            core.render.fx("sparks", f.x, f.y + f.size * 0.38, f.z, f.size * 0.6, 180, 230, 255, 255, k)
        elseif f.kind == "boom" then   -- a shock wave along the ground
            core.render.fx("ring", f.x, f.y, f.z, f.size, 255, 160, 70, 255, k)
        elseif f.kind == "shut" then
            core.render.fx("ring", f.x, f.y, f.z, f.size, 160, 120, 255, 255, k)
            core.render.fx("sparks", f.x, f.y + f.size * 0.55, f.z, f.size * 0.5, 220, 240, 255, 255, k)
        else
            core.render.fx("glow", f.x, f.y, f.z, f.size, 255, 190, 90, 255, k)
            core.render.fx("sparks", f.x, f.y, f.z, f.size, 255, 170, 60, 255, k)
        end
    end
    if fuse ~= 0 then
        local x, y, z = core.body_spot(fuse, HAND[1], HAND[2], HAND[3])
        if x then
            lit(x, y, z, 1 + math.min(1.2, (clock - fused) * 0.12))
            core.render.fx("smoke", x, y + 0.25 + clock % 0.6, z, 0.16 + clock % 0.6 * 0.3, 90, 88, 90, 180, clock % 0.6 / 0.6)
        end
    end
    local w = wick
    if w then lit(w[1] + 0.03, w[2] + 0.07, w[3] + 0.03, 0.7) end
    for _, c in crumbs do
        local fade = math.clamp((KEEP - c.age) / 4, 0, 1)
        local high = if c.flat == 1 then c.side * 0.45 else c.side
        core.render.box(c.x, c.y + high / 2, c.z, c.side, high, c.side, c.c[1], c.c[2], c.c[3], math.floor(255 * fade))
    end
    for _, p in puffs do
        local k = p.age / p.life
        core.render.fx("smoke", p.x, p.y, p.z, p.size * (1 + k * 1.5), p.grey, p.grey, p.grey + 4, 220, k)
    end
end)
return nil
