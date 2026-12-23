--!strict
-- Il Velo: a bridal veil with nobody in it, that crawls. It wants somebody
-- under it, and whoever that is fights as they never could: quicker, and with a
-- parry for every blow.
--
-- It swells first, as if there were a woman in it; then it dives. On one of the
-- dead it stays until an upward cut (the montante, or anything that lifts)
-- tears it off, and it hangs there in the air a while with nothing to do: that
-- is when it can be cut to rags. With no dead about, a player will do: only a
-- dash or a roll gets them out from under it.
local K = require("./compagnia")
local T = K.new()
type Body = K.Body

local HP = 34
K.kind("velo", HP, 3.0, "cimitero:velo")

type Veil = { b: Body, on: number, rests: number, p: number, bites: number, x: number, y: number, z: number, gx: number, gz: number, key: string, at: number }
local all: { Veil } = {}
local made = 0
local worn: { [number]: Veil } = {}          -- by who wears it

T.add = function(x: number, y: number, z: number): boolean
    local h = K.floor(x, y, z)
    if h == nil then return false end
    local b = K.spawn(T, nil, "velo", x, h, z, 1)
    if b == nil then return false end
    made += 1
    local v: Veil = { b = b, on = 0, rests = 1.2, p = 0, bites = 0, x = x, y = h, z = z, gx = x, gz = z, key = "velo" .. made, at = 0 }
    b.g = v
    K.does(b, "crawls", "striscia")
    table.insert(all, v)
    K.sound("velo_fruscio", x, h, z)
    return true
end

local function hangs(v: Veil, x: number, y: number, z: number)
    if v.on > 0 then worn[v.on] = nil end
    if v.on < 0 then core.player_factors(-v.on, 1, 1, 1, 1, "velo") end
    v.on = 0
    v.x, v.y, v.z = x, y, z
    K.does(v.b, "hangs", "appeso")
    K.sound("velo_strappo", x, y, z)
    K.tell("spezza", x, y + 1.2, z)
end

-- For lottatori.luau: a blow on whoever has it on. Nil: it goes through as usual.
local function over(id: number, m: any, p: number): (number?, boolean)
    local v = worn[id]
    if v == nil then return nil, false end
    if m.does == "lift" or m.does == "again" then
        local x, y, z = core.mob_pos(id)
        if x and y and z then hangs(v, x, y + 1.3, z) end
        K.stile.gain(p, 12)
        return nil, false
    end
    K.act(v.b, "burattina")
    v.at = K.clock + 0.4
    return 0, true
end

T.hit = function(b: Body, m: any): (number, boolean)
    local v = b.g :: Veil
    if v.on > 0 then return -1, false end
    b.after = function() end
    if b.does == "hangs" then return m.damage * 1.5 // 1, false end
    -- Flat on the ground, or full of air, there is little to cut.
    return if m.breaks or m.does == "floor" then m.damage else math.max(1, m.damage // 3), false
end
T.shut = function(b: Body): boolean return (b.g :: Veil).on ~= 0 end
T.busy = function(busy: { [number]: number })
    for _, v in all do if v.on < 0 or v.b.does == "dives" and v.at < 0 then busy[v.p] = (busy[v.p] or 0) + 1 end end
end

local function step(v: Veil, dt: number): boolean
    local b = v.b
    b.t += dt
    local x, y, z = core.mob_pos(b.id)
    local hp = core.mob_life(b.id)
    if x == nil or y == nil or z == nil or hp == nil then
        T.bodies[b.id] = nil
        if v.on > 0 then worn[v.on] = nil end
        return false
    end
    local p, far = K.nearest(x, y, z)
    if p == 0 or far > 64 then
        if v.on > 0 then worn[v.on] = nil end
        if v.on < 0 then core.player_factors(-v.on, 1, 1, 1, 1, "velo") end
        K.gone(T, b)
        return false
    end
    v.p = p
    if hp <= 1 and v.on == 0 then
        K.sound("velo_strappo", x, y, z)
        K.falls(T, b, 0, 0)
        K.stile.pay(p, 9)
        K.stile.gain(p, 12)
        return false
    end
    local px, py, pz = core.player_pos(p)
    if px == nil or py == nil or pz == nil then return true end
    if v.on > 0 then
        local wx, wy, wz = core.mob_pos(v.on)
        if wx == nil or wy == nil or wz == nil or core.mob_life(v.on) == nil then
            hangs(v, x, y + 0.6, z)
            return true
        end
        if K.clock > v.at then K.act(b, "avvolge") end
        core.mob_place(b.id, wx, wy, wz)
        core.mob_face(b.id, px, pz)
        return true
    elseif v.on < 0 then
        local q = -v.on
        local wx, wy, wz = core.player_pos(q)
        if wx == nil or wy == nil or wz == nil or b.t > 5 or K.duello.dodging(q) then
            if K.duello.dodging(q) then K.stile.gain(q, 10) end
            hangs(v, wx or x, (wy or y) + 1.0, wz or z)
            return true
        end
        core.mob_place(b.id, wx, wy, wz)
        v.bites -= dt
        if v.bites <= 0 then
            v.bites = 0.9
            core.damage(q, 1)
            K.sound("velo_fruscio", wx, wy, wz)
        end
        return true
    end
    if b.does == "hangs" then
        core.mob_place(b.id, v.x, v.y + math.sin(K.clock * 1.6) * 0.08, v.z)
        if b.t > 4.5 then
            local h = K.floor(v.x, v.y, v.z) or y
            core.mob_place(b.id, v.x, h, v.z)
            K.does(b, "crawls", "striscia")
            v.rests = 1.5
        end
        return true
    end
    -- Whom it wants: the nearest of the dead with nothing on, or else whoever is alive.
    local want, wx, wy, wz = 0, px, py, pz
    local best = 15.0
    for _, id in K.F.wearers() do
        local mx, my, mz = core.mob_pos(id)
        if mx and my and mz and worn[id] == nil then
            local d = math.sqrt((mx - x) ^ 2 + (mz - z) ^ 2)
            if d < best and math.abs(my - y) < 3 then best, want, wx, wy, wz = d, id, mx, my, mz end
        end
    end
    local dx, dz = wx - x, wz - z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    dx, dz = dx / flat, dz / flat
    if b.does == "swells" then
        core.mob_face(b.id, wx, wz)
        if b.t > 1.1 then
            K.does(b, "dives", "tuffo")
            v.gx, v.gz = x + dx * math.min(flat + 0.8, 5.5), z + dz * math.min(flat + 0.8, 5.5)
            v.x, v.y, v.z = x, y, z
            v.at = if want == 0 then -1 else 0
            K.sound("velo_tuffo", x, y, z)
        end
    elseif b.does == "dives" then
        local u = math.clamp(b.t / 0.45, 0, 1)
        local ax, az = v.x + (v.gx - v.x) * u, v.z + (v.gz - v.z) * u
        if K.clear(ax, v.y, az) then core.mob_place(b.id, ax, v.y + math.sin(u * math.pi) * 1.3, az) else b.t = 0.46 end
        if flat < 1.15 and math.abs(wy - v.y) < 1.8 then
            if want ~= 0 then
                v.on = want
                worn[want] = v
                K.does(b, "worn", "avvolge")
                K.F.quickens(want)
                K.sound("velo_avvolge", wx, wy, wz)
                K.tell("anello", wx, wy, wz)
                return true
            elseif v.at < 0 and K.duello.reaches(p, 1, dx, dz) then
                v.on, v.bites = -p, 0.9
                K.does(b, "worn", "avvolge")
                core.player_factors(p, 0.4, 1, 1, 1, "velo")
                core.notice(p, "Il Velo ti è addosso! Schiva per liberarti.")
                K.sound("velo_avvolge", wx, wy, wz)
                return true
            end
        end
        if b.t > 0.6 then
            K.does(b, "crawls", "striscia")
            v.rests = 1.6
        end
    else
        v.rests -= dt
        if v.rests <= 0 and flat < 4.4 and (want ~= 0 or K.F.may(p, -dx, -dz, flat)) then
            if want == 0 then K.F.takes(p) end
            core.mob_place(b.id, x, y, z)
            K.does(b, "swells", "gonfia")
            K.glint(b)
            K.sound("velo_gonfia", x, y, z)
        elseif b.t > 0.35 then
            b.t = 0
            K.act(b, "striscia")
            core.mob_goto(b.id, wx // 1, (wy + 0.01) // 1, wz // 1)
        end
    end
    return true
end

T.step = function(dt: number)
    for i = #all, 1, -1 do if not step(all[i], dt) then table.remove(all, i) end end
end
return { add = T.add, over = over, worn = worn }
