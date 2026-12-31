--!strict
-- The direction, on a player's machine: down in the crypt the world is seen
-- from the eyes; past its door the camera steps out of them and is a stage's.
-- The mouse turns it, and it stays where it was turned. Left alone it stands
-- where each place looks best and pans after whoever plays in it, slowly; and
-- while somebody is aimed at it keeps behind the one with the other in front.
--
-- And the keys of the fight, said to duello.luau as what the stick and the
-- buttons do as the camera sees them.
local L = require("./layout")
local R = require("./rise")
local oscuro = require("./oscuro")
local missioni = require("./missioni")
local rovescio = require("./rovescio")
local G, AX = L.G, L.AX

local clock = 0.0                          -- seconds this world has been on
local on = false
local yaw, pitch, dist = 180.0, 14.0, 8.0
local seen_yaw = 180.0                     -- where it is going, which yaw is a moment behind
local hand = 0.0                           -- seconds left in which it is the mouse's and nobody else's
local own = false                          -- they turn it themselves: no place turns it back
local tilt = 0.0                           -- how much higher or lower the mouse has it
local opening = 0.0                        -- seconds left of the first shot, out of the crypt
local last = 0.0
local target = 0
local boss = 0                             -- kept in the picture with them, aimed at or not
local giant = false                        -- and is as tall as a house
local scene = false               -- somebody talks: the lens comes near
local foes_by = false                      -- some of the dead are near: the hands are for them
local down: { [string]: boolean } = {}
local shake, shake_t = 0.0, 0.0
local told_yaw, told_at = 999.0, 0.0
local shot_again, held_blade = 0.0, -1.0
local card, dodge = 0.0, 0.0
local RISE = 1.7                           -- seconds the lens takes out of the eyes and up behind them, and back
local rising = 0.0                         -- of them, left
local lx, lz, moving = 0.0, 0.0, 0.0
local ox, oz = 0.0, 0.0
local cut_r = 0.0
local clock_up = 0.0                       -- the clock of the village strikes: for how long it is still looked up at
local don_side = 0                         -- the side it goes round by, 1 or -1; 0: not chosen yet
local don, dfx, dfz, don_all = 0.0, 0.0, 1.0, 2.0         -- something found: seconds left of its shot, and which way they face
local behind = 0.0                         -- seconds it still takes to go back behind them after it
local sky, sky_x, sky_y, sky_z = 99.0, 0.0, 0.0, 0.0      -- a soul going up: for how long, and from where
local sky_side = 0.0                       -- how far round the line to it the lens stands, in degrees; 0: not chosen yet
local wide = 55.0
local beside = 1.0                         -- which side of whoever it aims at the lens keeps to

core.register_key("bersaglio", "X", "Cimitero: altro bersaglio")
core.register_key("provoca", "G", "Cimitero: provoca")
core.register_key("guanto", "C", "Cimitero: guanto demoniaco")
core.register_key("scatto", "CTRL", "Cimitero: scatto")

local function near(a: number, b: number): number return (a - b + 540) % 360 - 180 end
local function say(text: string) core.net.send(0, text) end

-- Which way the stick is held, as the picture has it.
local function stick(): string
    if down.key_s then return "b" elseif down.key_w then return "f" elseif down.key_a then return "l" elseif down.key_d then return "r" end
    return "-"
end

-- Each place's shot: the way it looks (nil: after whoever walks), how high and how far.
local function shot(x: number, y: number, z: number): (number?, number, number)
    local u = x - AX
    if L.in_borgo(z) then return nil, if z > 1104 then 3 elseif z < 1050 then 5 else 10, 9.5 end                      -- the village in the void
    if L.in_duomo(z) and not L.upside(z) then return if z < 1592 then 180 else nil, if z < 1592 then 7 else 9, if z < 1592 then 10.5 else 11 end     -- the way to the great cathedral, and in it
    if L.upside(z) then return nil, 15, 11 end                                                -- on the vaults
    if u < -10 and u > -20 and z > 145 and z < 155 then return nil, if y > G + 28 then 16 else 38, if y > G + 28 then 6 else 4.5 end   -- up the bell tower
    if z > 214 and math.abs(u) < 24 and y > G - 1 then return nil, 20, 10.5 end                -- the court of the wedding
    if y < G - 1 then return nil, 30, 6.5 end                                                 -- ossuary and flooded crypt
    if math.abs(u) < 13 and z > 151 and z < 214 then return if z > 192 then nil else 180, 13, 10 end   -- the nave
    if u * u + (z - 90) ^ 2 < 13 * 13 then return nil, 21, 11.5 end                           -- round the lady
    if math.abs(u) < 8 and z < 150 then return if z > 128 then 180 else nil, 12, 8.5 end      -- the avenue
    if u > 13 and u < 30 and z > 34 and z < 52 then return nil, 26, 8 end                     -- the gravedigger's
    return nil, 18, 9
end

local function set(want: boolean)
    if want == on then return end
    on = want
    target = 0
    core.outline(0)
    if on then
        opening = if card == 0 then 3.4 else RISE
        -- Out of their eyes, the way they look, over the shoulder and up: one move, with no cut. Never from ahead, or the
        -- key they hold would walk them back in.
        local vx, _, vz = core.player_look(1)
        yaw = if vx then 180 + math.clamp(near(math.deg(math.atan2(vx, -vz)), 180), -50, 50) else 180
        seen_yaw, pitch, dist, rising = yaw, 10, 2.4, RISE + 0.3
        if card == 0 then card = 14 end
        hand, own, tilt = 0, false, 0
        core.view_mouse(true)
        say("duello\t1")
    else
        core.iso_view(0, seen_yaw, 14, 60, RISE * 0.8)                     -- and back down into them
        core.view_cut()
        core.view_mouse(false)
        say("duello\t0")
    end
end

-- Round the lens: to its side, above it, and ahead of it.
local LENS = { { 0, 0, 0 }, { -1, 0, 0 }, { 1, 0, 0 }, { 0, 0.7, 0 }, { 0, -0.7, 0 }, { -1.3, 0, 1.4 }, { 1.3, 0, 1.4 } }

local function frame()
    local now = clock
    local dt = math.clamp(now - last, 0, 0.1)
    last = now
    -- What the keys do steps aside as soon as there is somebody to see.
    card = if on and card > 0 then math.max(card - dt * (if foes_by or target ~= 0 or scene then 7 else 1), 0.001) else card
    dodge = math.max(0, dodge - dt)
    local x, y, z = core.player_pos(1)
    if x == nil then return end
    local inside = L.in_crypt(x, y, z)
    if inside then set(false) elseif not on and z > L.PORTA_Z then set(true) end
    -- Something is found: from the eyes the lens comes round in front to see it, and goes back.
    if don > 0 then
        don -= dt
        if don <= 0 then behind = 1.5 end
        local front = math.deg(math.atan2(-dfx, dfz))
        if not on then
            if don > 0 then
                -- Round the side with more room, and as near as the whole of its way there asks: no lamp comes before it.
                local function room(side: number): number
                    local least = 5.0
                    for a = 16, 56, 8 do
                        local r = math.rad(front + side * a)
                        for _, up in { 0.17, 0 } do
                            local _, _, _, wall = core.raycast(x, y + 1.6, z, -math.sin(r) * 0.98, up, math.cos(r) * 0.98, 5)
                            least = math.min(least, wall or 5)
                        end
                    end
                    return least
                end
                if don_side == 0 then don_side = if room(1) >= math.min(room(-1), 4.4) then 1 else -1 end
                core.iso_view(math.clamp(room(don_side) - 0.4, 1.4, if don_all > 2.2 then 4.4 else 2.5),
                    front + don_side * (28 + (1 - don / don_all) * 16), 10, 55, 0.5)
            else
                core.iso_view(0, math.deg(math.atan2(dfx, -dfz)), 10, 60, 0.8)
                say("visto")
            end
        end
    end
    if not on then return end
    if rovescio.frame(x, y, z) then
        -- The one scene that is directed: taken up again from where it leaves the lens.
        local to = rovescio.leaves
        seen_yaw, yaw, pitch, dist, tilt, own, hand, rising = to.yaw, to.yaw, to.pitch, to.dist, 0, false, 0, 0
        ox, oz, moving = x, z, 0
        return
    end

    -- Where they are going, as long as they are.
    local gx, gz = (x - ox), (z - oz)
    -- Through the arch in the side aisle: it opens the other way it faces, and the lens goes round with them.
    if math.abs(gz) > 100 and L.in_duomo(z) ~= L.in_duomo(oz) and math.min(z, oz) < 300 then
        local by = if L.in_duomo(z) then -90 else 90
        yaw, seen_yaw = (yaw + by) % 360, (seen_yaw + by) % 360
    end
    ox, oz = x, z
    local went = math.sqrt(gx * gx + gz * gz)
    if went > 0.6 * dt and went < 2 then
        lx, lz = lx + (gx / went - lx) * math.min(1, dt * 6), lz + (gz / went - lz) * math.min(1, dt * 6)
        moving = math.min(1, moving + dt * 2)
    else
        moving = math.max(0, moving - dt * 3)
    end

    -- A soul goes up: the lens gets down behind them and looks after it, unless there is somebody to fight.
    sky += dt
    local rises = sky < R.GONE + 1.7 and not foes_by and target == 0 and boss == 0 and don <= 0 and opening <= 0
        and (sky_x - x) ^ 2 + (sky_z - z) ^ 2 < 14 * 14

    -- The mouse, first: what it says is done at once.
    local mx, my = core.view_mouse(true)
    hand = math.max(0, hand - dt)
    if mx and my and (mx ~= 0 or my ~= 0) and opening <= 0 and don <= 0 and not rises then
        own = true
        hand = if target ~= 0 then 0.9 elseif boss ~= 0 then 3 else 2
        seen_yaw = (seen_yaw + mx) % 360
        yaw = (yaw + mx) % 360
        tilt = math.clamp(tilt + my, -50, 45)
    end

    local want: number?, up: number, far: number = shot(x, y, z)
    if own then want = nil end
    local rate = 1.1
    local tx, ty, tz
    if target ~= 0 or boss ~= 0 then tx, ty, tz = core.mob_pos(if target ~= 0 then target else boss) end
    if scene then
        local ox, oy, oz = oscuro.where()
        if ox then tx, ty, tz = ox, oy, oz end      -- Death comes, or goes: the picture is hers
    end
    local veiled = ty ~= nil and ty < G - 3 and y > G - 1             -- gone into her veil
    if don > 0 then
        want, up, far, rate = math.deg(math.atan2(-dfx, dfz)) + 28, 10, 3, 7
    elseif behind > 0 and target == 0 and boss == 0 and opening <= 0 then
        behind -= dt
        want, rate = math.deg(math.atan2(dfx, -dfz)), 5
    elseif opening > 0 then
        opening -= dt
        want = 180
        up, far = 11, if opening > 2 then 4 else 9
    elseif rises then
        local dx, dz = sky_x - x, sky_z - z
        local flat = math.sqrt(dx * dx + dz * dz)
        local line = if flat > 0.8 then math.deg(math.atan2(dx, -dz)) else seen_yaw
        if sky_side == 0 then
            -- Behind them, on the side it is already if it can: where neither a wall nor a tree is between it and the sky.
            local first = if near(seen_yaw, line) < 0 then -1 else 1
            local best = -99.0
            for _, a in { 16, -16, 30, -30, 46, -46 } do
                local r = math.rad(line + a * first)
                local bx, bz = -math.sin(r), math.cos(r)
                local _, _, _, wall = core.raycast(x, y + 1.6, z, bx, -0.15, bz, 5)
                local back = math.min((wall or 5) - 0.5, 4)
                local lx0, ly0, lz0 = x + bx * back, y + 0.9, z + bz * back
                -- What it has to see: the soul all the way up, whoever looks, and the air on either side of them.
                local score = back * 0.5 - math.abs(a) * 0.012
                for _, e in { { sky_x, sky_y + 1, sky_z }, { sky_x, sky_y + 4, sky_z }, { sky_x, sky_y + R.HIGH + 1, sky_z }, { x, y + 1.7, z },
                              { x - bz * 1.6, y + 2.2, z + bx * 1.6 }, { x + bz * 1.6, y + 2.2, z - bx * 1.6 }, { x - bz * 2, y + 4.5, z + bx * 2 }, { x + bz * 2, y + 4.5, z - bx * 2 } } do
                    local ex, ey, ez = e[1] - lx0, e[2] - ly0, e[3] - lz0
                    local long = math.max(math.sqrt(ex * ex + ey * ey + ez * ez), 0.1)
                    local _, _, _, hit = core.raycast(lx0, ly0, lz0, ex / long, ey / long, ez / long, long)
                    if hit == nil then score += 1 end
                end
                -- Nor a mushroom against the glass, down where it ends up.
                for _, k in { 0.9, 1.5, 2.1, 2.7 } do
                    for _, side in { -0.9, 0, 0.9 } do
                        local at = core.get_block((x + bx * k - bz * side) // 1, (y + 0.5) // 1, (z + bz * k + bx * side) // 1)
                        if at and at ~= 0 then score -= 1.5 end
                    end
                end
                if score > best then best, sky_side = score, a * first end
            end
        end
        want = line + sky_side
        -- As high as it has got, seen from where the lens is, with the ground still in the picture for as long as it can be.
        local lens = math.max(dist, 2.4) * math.cos(math.rad(pitch))
        local over = sky_y + R.up(sky) + 1.2 - (y + 1.6 + dist * math.sin(math.rad(pitch)))
        local high = math.deg(math.atan2(over, lens + flat * 0.8))
        up = math.clamp(13 - high, -28, 10)
        far, rate = 5.4 - 2.8 * math.clamp((sky - R.RISES) / 4, 0, 1), 2.2
    elseif tx and ty and tz and not veiled then
        local dx, dz = tx - x, tz - z
        local flat = math.sqrt(dx * dx + dz * dz)
        -- From beside the line between the two, on the side it is already, or whoever aims hides whom they aim at.
        if flat > 1.2 then
            local line = math.deg(math.atan2(dx, -dz))
            local off = near(seen_yaw, line)
            if math.abs(off) > 8 then beside = math.sign(off) end
            if scene and boss ~= 0 and oscuro.where() then
                -- With Death there: from the side that spreads the three of them out, or whoever looks hides whom she speaks to.
                local hx, _, hz = core.mob_pos(boss)
                if hx and hz then
                    local d = near(math.deg(math.atan2(hx - x, -(hz - z))), line)
                    if math.abs(d) > 4 then beside = -math.sign(d) end
                end
            end
            want = line + beside * math.clamp(44 - flat * 3, 14, 36)
        else
            want = nil
        end
        up = math.clamp(21 - (ty - y) * 3, 10, 34)
        far = math.clamp(5.6 + flat * 0.45, 6, 13)
        rate = 3.6
        if target ~= 0 then core.outline(target, 235, 70, 100, 3, 255) else
            rate = 1.8
            if scene then core.outline(0) else core.outline(boss, 150, 110, 235, 2, 200) end
            up = math.clamp(up, 14, 26) - math.clamp((flat - 6) * 0.7, 0, 9)    -- lower, the farther she is
            far = math.clamp(7 + flat * 0.4, 8, 12)
            -- When they talk: low, near, and from the side, with a face to see.
            if scene and want then
                want += beside * (62 - math.clamp((flat - 2.8) * 13, 0, 32) - math.clamp(44 - flat * 3, 14, 36))
                up = 20
                far = 5.2
            end
        end
        if giant and (target == 0 or target == boss) then                  -- all of him, and the twelve candles
            up = 6 + math.clamp((flat - 5) * 0.5, 0, 5)
            far = math.clamp(8.5 + flat * 0.2, 9, 12)
        end
    elseif want == nil and moving > 0.3 then
        -- After them, less the more they come towards it: walked at, it stands still.
        local going = math.deg(math.atan2(lx, -lz))
        local off = near(going, seen_yaw)
        if math.abs(off) < 150 then want = seen_yaw + off * math.cos(math.rad(off / 2)) end
        rate = 0.9 * moving
    end
    if target == 0 and boss == 0 and foes_by and opening <= 0 then up = math.max(up, 24) end          -- over their shoulder, to see who is ahead
    if hand > 0 and don <= 0 and opening <= 0 and not rises then want = nil end
    if want then seen_yaw += near(want, seen_yaw) * (1 - math.exp(-dt * rate)) end
    if clock_up > 0 then
        clock_up -= dt
        if target == 0 then
            seen_yaw += near(180, seen_yaw) * (1 - math.exp(-dt * 2))
            up, far = -28, 5.5
            tilt *= math.exp(-dt * 3)
        end
    end
    if rises then tilt *= math.exp(-dt * 3) end
    wide += ((if clock_up > 0 then 98 elseif rises and sky > 1 then 74 else 55) - wide) * (1 - math.exp(-dt * 1.4))
    pitch += (up - pitch) * (1 - math.exp(-dt * 2.5))

    yaw += near(seen_yaw, yaw) * (1 - math.exp(-dt * 7))

    -- Nearer where a wall is behind it; what is thin is seen through instead.
    local p = math.clamp(pitch + tilt, -28, 70)
    tilt = p - pitch                          -- no more kept than there is room for, or it would have to be undone
    local room = far
    local open, near_lens = 0.0, far + 0.5
    for _, a in { -7, 0, 7 } do
        local r, q = math.rad(yaw + a), math.rad(p)
        local _, _, _, wall = core.raycast(x, y + 1.6, z, -math.sin(r) * math.cos(q), math.sin(q), math.cos(r) * math.cos(q), far + 0.5)
        open = math.max(open, wall or far + 0.5)
        -- Something thin is seen through where it stands by them, and not with the lens against it.
        if wall and wall > far * 0.55 then near_lens = math.min(near_lens, wall) end
    end
    room = math.clamp(math.min(open, near_lens) - 0.5, 2.4, far)
    -- And never inside a lamp or a tree, nor with one beside the lens.
    do
        local r, q = math.rad(yaw), math.rad(p)
        local bx, by, bz = -math.sin(r) * math.cos(q), math.sin(q), math.cos(r) * math.cos(q)
        local sx, sz = math.cos(r), math.sin(r)
        while room > 2.4 do
            local clear = true
            for _, e in LENS do
                local k = room - e[3]
                local at = core.get_block((x + bx * k + sx * e[1]) // 1, (y + 1.6 + by * k + e[2]) // 1, (z + bz * k + sz * e[1]) // 1)
                if at and at ~= 0 and core.node_solid(at) then
                    clear = false
                    break
                end
            end
            if clear then break end
            room -= 0.4
        end
        room = math.max(room, 2.4)
    end
    dist += (room - dist) * (1 - math.exp(-dt * (if room < dist then 12 else 2)))
    cut_r = 1.6
    -- In the void there is nothing behind a wall that is looked through, and the hole shows black: only when there is one.
    if L.nowhere(z) then
        local r, q = math.rad(yaw), math.rad(p)
        local _, _, _, wall = core.raycast(x, y + 1.2, z, -math.sin(r) * math.cos(q), math.sin(q), math.cos(r) * math.cos(q), dist)
        if wall == nil or wall >= dist then cut_r = 0 end
    end
    if cut_r > 0 then core.view_cut(x, y + 0.9, z, cut_r) else core.view_cut() end

    shake = math.max(0, shake - dt * 14)
    shake_t += dt
    local s = shake * 0.35
    core.iso_view(dist * (1 - s * 0.02), yaw + math.sin(shake_t * 71) * s, p + math.sin(shake_t * 93) * s, wide, if rising > 0 then RISE else 0)
    rising -= dt

    if math.abs(near(seen_yaw, told_yaw)) > 3 and now - told_at > 0.08 then
        told_yaw, told_at = seen_yaw, now
        say(string.format("regia\t%.0f", yaw))
    end
    if down.mouse_right and now >= shot_again then
        shot_again = now + 0.18
        say("luce")
    end
    if held_blade >= 0 and now - held_blade > 0.22 then
        held_blade = -1
        if down.mouse_left then say("su\t1") end
    end
end

core.event.on("core:input", function(ev)
    local a = ev.action :: string
    if string.sub(a, -3) == "_up" then
        local k = string.sub(a, 1, -4)
        down[k] = nil
        if on and k == "mouse_left" then say("su\t0") end
        if on and k == "key_shift" then
            target = 0
            core.outline(0)
            say("mira\t0")
        end
        return
    end
    down[a] = true
    if a == "mouse_right" and core.held_item(1) == "cimitero:guanto" then
        ev.cancel = true
        say("infila")
        return
    end
    if not on then return end
    if rovescio.on then
        ev.cancel = true
        return
    end
    if a == "key_w" or a == "key_a" or a == "key_s" or a == "key_d" then say("verso\t" .. stick()) end
    if a == "mouse_left" then
        ev.cancel = true
        say(string.format("regia\t%.0f", yaw))
        say("colpo\t" .. stick())
        held_blade = clock
    elseif a == "mouse_right" then
        -- With nobody to fight it is still a hand held out: a word with a soul, a stone to read.
        if target ~= 0 or foes_by then ev.cancel = true else say("tocca") end
        say("luce")
        shot_again = clock + 0.18
    elseif a == "key_space" then
        ev.cancel = true
        say(string.format("regia\t%.0f", yaw))
        say("salto\t" .. stick())
    elseif a == "key_shift" then
        say(string.format("regia\t%.0f", yaw))
        say("mira\t1")
    elseif a == "key_guanto" or a == "key_scatto" then
        say(string.format("regia\t%.0f", yaw))
        say((if a == "key_guanto" then "guanto\t" else "scatto\t") .. stick())
    elseif a == "key_bersaglio" then say("altro")
    elseif a == "key_provoca" then say("provoca") end
end)

-- ---------------------------------------------------------------- what flies about
local gloved = false
local APERTA, CHIUSA = 0, 0
type Spark = { how: string, kind: string, x: number, y: number, z: number, t: number, long: number, x2: number, y2: number, z2: number, n: number, px: number, py: number, pz: number }
local sparks: { Spark } = {}
local function add(kind: string, long: number, x: number, y: number, z: number, x2: number?, y2: number?, z2: number?, n: number?, how: string?): Spark
    local s: Spark = { kind = kind, x = x, y = y, z = z, t = 0, long = long, x2 = x2 or 0, y2 = y2 or 0, z2 = z2 or 0, n = n or 0, how = how or "", px = 0, py = 0, pz = 0 }
    table.insert(sparks, s)
    return s
end
-- Where the one it is about is: n is 1 for whoever plays here; of anybody else only where they were is known (duello.luau, round).
local function whose(s: Spark): (number?, number, number)
    if s.n == 1 then
        local x, y, z = core.player_pos(1)
        if x and y and z then return x, y, z end
        return nil, 0, 0
    end
    return s.px, s.py, s.pz
end
local SWEEP = { cut1 = 1, cut2 = -1, air1 = 1, air2 = 2, cut3 = 3, drop = 3, lift = 4, thrust = 5, flurry = 5, sweep = 6, spin_l = 2, spin_r = 2,
                moon = 2, arrow = 5, wheel_l = 7, wheel_r = 7, slam = 3, hurl = 2, again = 4, pala1 = 1, pala2 = -1, pala3 = 3, pala_f = 5, pala_b = 4, pala_giu = 3,
                falce1 = 1, falce2 = -1, falce3 = 2, falce_f = 5, falce_b = 4, falce_su = 7, falce_giu = 3 }
-- The run of blows as it goes, by name, with the key that made each what it is.
local run: { { string } } = {}
local run_t = 9.0
local KEYS: { [string]: string } = { f = "W", b = "S", l = "A", r = "D" }

core.event.on("core:net_message", function(ev)
    local w = string.split(ev.text :: string, "\t")
    local function n(i: number): number return tonumber(w[i]) or 0 end
    local function round(s: Spark) s.px, s.py, s.pz = n(#w - 2), n(#w - 1), n(#w) end
    if w[1] == "mira" then
        target = n(2)
        core.outline(0)
    elseif w[1] == "nozze" then
        if w[2] == "camera" then boss, giant = n(3), n(4) == 1 elseif w[2] == "scena" then
            boss, scene = n(3), n(3) ~= 0
            target = 0
            core.outline(0)
        elseif w[2] == "scossa" then shake = math.max(shake, n(3) * 1.6) end
    elseif w[1] == "mossa" then
        if n(4) <= 1 and #run > 0 and w[2] ~= "rilancio" or #run >= 8 or run_t > 2 then run = {} end
        local with = w[3] or ""
        local made = KEYS[string.sub(with, -1)] or ""
        if #with == 2 then made = if made == "" then "C" else made .. " C" end
        table.insert(run, { made, w[2] or "" })
        run_t = 0
    elseif w[1] == "mano" then
        round(add("mano", if w[3] == "plunge" then 0.75 elseif w[3] == "whip" then 0.66 elseif w[3] == "bust" then 0.64 else 0.55, 0, 0, 0, n(5), n(4), n(6), n(2), w[3]))
    elseif w[1] == "scatto" then
        round(add("scatto", 0.36, n(5), n(6), n(7), n(3), 0, n(4), n(2)))
    elseif w[1] == "graffio" then add("graffio", 0.42, n(2), n(3), n(4), n(5), 0, n(6), 0, w[7])
    elseif w[1] == "trova" then round(add(if w[5] == "spada" then "alza" else "infila", if w[5] == "spada" then 1.7 else 1.0, 0, 0, 0, n(3), 0, n(4), n(2)))
    elseif w[1] == "guarda" then dfx, dfz, don, don_all, don_side = n(2), n(3), n(4), n(4), 0
    elseif w[1] == "guanto" then
        gloved = w[2] == "1"
        if gloved and on then card = math.max(card, 8) end
    elseif w[1] == "ascende" then sky, sky_x, sky_y, sky_z, sky_side = 0, n(3), n(4), n(5), 0
    elseif w[1] == "gira" then seen_yaw, yaw, moving = n(2), n(2), 0              -- come out somewhere else: the way that place is looked at
    elseif w[1] == "borgo" then if w[2] == "orologio" then clock_up = 7.5 end
    elseif w[1] == "vicini" then foes_by = w[2] == "1"
    elseif w[1] == "scossa" then shake = math.max(shake, n(2) * 1.6)
    elseif w[1] == "schivata" then dodge = 0.9
    elseif w[1] == "urto" then add(if n(5) == 1 then "parata" else "urto", 0.28, n(2), n(3), n(4))
    elseif w[1] == "lume" then add("lume", 0.22, n(2), n(3), n(4), n(5), n(6), n(7))
    elseif w[1] == "anello" then add("anello", 0.4, n(2), n(3), n(4))
    elseif w[1] == "botto" then add("botto", 0.6, n(2), n(3), n(4))
    elseif w[1] == "spezza" then add("spezza", 0.5, n(2), n(3), n(4))
    elseif w[1] == "battuta" then add("battuta", 0.7, n(2), n(3), n(4))
    elseif w[1] == "schiena" then add("schiena", 0.95, 0, 0, 0, n(3), 0, 0, n(2))
    elseif w[1] == "lampo" then add("lampo", 0.5, 0, 0, 0, 0, 0, 0, n(2))
    elseif w[1] == "scia" then round(add(w[3], 0.34, 0, 0, 0, n(4), 0, n(5), n(2))) end
end)

-- The great hand of light that comes out of the glove: where it is, which way it points, what is between it and the arm.
local function the_hand(s: Spark, t: number)
    local x, y, z = whose(s)
    if x == nil then return end
    if APERTA == 0 then APERTA, CHIUSA = core.model_id("cimitero:mano_aperta"), core.model_id("cimitero:mano_chiusa") end
    local fx, sec = core.render.fx, s.t
    -- Out of the left shoulder.
    local ax, ay, az = x + s.x2 * 0.35 + s.z2 * 0.3, y + 1.25, z + s.z2 * 0.35 - s.x2 * 0.3
    local bx, by, bz, shut, size = ax, ay, az, false, 1.15
    local mx, my, mz
    if s.y2 ~= 0 then mx, my, mz = core.mob_pos(s.y2) end
    if s.how == "grab" then
        local gx, gy, gz = x + s.x2 * 9, y + 1.2, z + s.z2 * 9
        if mx and my and mz then gx, gy, gz = mx, my + 0.9, mz end
        local k = if sec < 0.13 then sec / 0.13 elseif mx then 1 else math.max(0, 1 - (sec - 0.13) / 0.3)
        bx, by, bz = ax + (gx - ax) * k, ay + (gy - ay) * k, az + (gz - az) * k
        shut = sec > 0.13
    elseif s.how == "shove" then
        local k = math.clamp((sec - 0.1) / 0.1, 0, 1)
        bx, by, bz, size = ax + s.x2 * 3.6 * k, ay, az + s.z2 * 3.6 * k, 1.15 + 0.6 * k
    elseif s.how == "hook" then
        local k = math.clamp((sec - 0.08) / 0.16, 0, 1)
        local o = math.rad(-50 + 130 * k)
        bx, by, bz, shut, size = x + s.x2 * 1.7 * math.cos(o), y + 1 + 1.9 * math.sin(o), z + s.z2 * 1.7 * math.cos(o), true, 1.35
    elseif mx and my and mz then
        bx, by, bz, shut = mx, my + 1.0, mz, true
    end
    local dx, dy, dz = bx - ax, by - ay, bz - az
    local flat = math.sqrt(dx * dx + dz * dz)
    if flat < 0.05 then dx, dz, flat = s.x2 * 0.05, s.z2 * 0.05, 0.05 end
    local fade = math.clamp((1 - t) * 4, 0, 1)
    -- The model points along -z about its wrist: the palm is where it is wanted, the wrist behind it.
    local l = math.max(math.sqrt(dx * dx + dy * dy + dz * dz), 0.05)
    local back = math.min(0.6 * size, l)
    core.render.model(if shut then CHIUSA else APERTA, bx - dx / l * back, by - dy / l * back, bz - dz / l * back, math.atan2(-dx, -dz), size, math.atan2(dy, flat), 0, 0, 0.85 * fade)
    for j = 0, 8 do
        local q = j / 8
        local w = math.sin(q * 9 + sec * 30) * 0.09
        fx("glow", ax + dx * q * 0.85, ay + dy * q * 0.85 + w, az + dz * q * 0.85, 0.2 + 0.12 * q, 180, 90, 255, 170 * fade // 1, 0.25)
    end
    fx("streak", ax, ay, az, 0.12, 225, 170, 255, 220 * fade // 1, 0.3, bx - dx / l * back, by - dy / l * back, bz - dz / l * back)
    fx("glow", bx, by, bz, 1.1 * size, 190, 90, 255, 90 * fade // 1, 0.2)
end

core.render.pass("cimitero:duello", 72, function()
    for i = #sparks, 1, -1 do
        local s = sparks[i]
        local t = s.t / s.long
        local fx = core.render.fx
        if s.kind == "urto" then
            fx("sparks", s.x, s.y, s.z, 1.1, 255, 220, 190, 255, t)
            fx("glow", s.x, s.y, s.z, 0.9 * (1 - t), 255, 120, 150, 220, t)
        elseif s.kind == "parata" then
            fx("sparks", s.x, s.y, s.z, 0.8, 190, 200, 255, 255, t)
        elseif s.kind == "lume" then
            fx("streak", s.x + (s.x2 - s.x) * t * 0.6, s.y + (s.y2 - s.y) * t * 0.6, s.z + (s.z2 - s.z) * t * 0.6, 0.14, 210, 150, 255, 255, 0.3,
               s.x + (s.x2 - s.x) * math.min(1, t + 0.4), s.y + (s.y2 - s.y) * math.min(1, t + 0.4), s.z + (s.z2 - s.z) * math.min(1, t + 0.4))
            fx("glow", s.x2, s.y2, s.z2, 0.45, 210, 150, 255, 230 * t // 1, t)
        elseif s.kind == "anello" then
            fx("ring", s.x, s.y + 0.1, s.z, 1.5, 200, 150, 255, 230, t)
        elseif s.kind == "botto" then
            fx("ring", s.x, s.y + 0.1, s.z, 3.6, 255, 150, 190, 255, t)
            fx("smoke", s.x, s.y + 0.4, s.z, 1.6, 96, 80, 100, 170, t)
        elseif s.kind == "spezza" then
            fx("sparks", s.x, s.y, s.z, 1.6, 190, 110, 255, 255, t)
            fx("ring", s.x, s.y - 1.1, s.z, 2.2, 190, 110, 255, 220, t)
        elseif s.kind == "battuta" then
            -- The first beat of the bar, on the ground round them.
            fx("ring", s.x, s.y + 0.08, s.z, 1.5, 255, 214, 150, 200, t)
            fx("glow", s.x, s.y + 0.9, s.z, 1.5 * (1 - t), 200, 170, 255, 60, t)
        elseif s.kind == "schiena" then
            -- Between the shoulders of the one whose turn it is, away from the one it holds.
            local x, y, z = core.mob_pos(s.n)
            local ox, _, oz = core.mob_pos(s.x2)
            if x and y and z and ox and oz then
                local dx, dz = x - ox, z - oz
                local l = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
                local k = math.sin(math.min(1, t * 1.05) * math.pi) ^ 0.5
                fx("glow", x + dx / l * 0.34, y + 1.15, z + dz / l * 0.34, 0.42 * k, 255, 190, 90, 255 * k // 1, 0.2)
                fx("glow", x + dx / l * 0.36, y + 1.15, z + dz / l * 0.36, 0.16 * k, 255, 250, 220, 255 * k // 1, 0.2)
            end
        elseif s.kind == "scatto" then
            local x, y, z = whose(s)
            if x then
                for j = 0, 9 do
                    local q = j / 9
                    fx("glow", s.x + (x - s.x) * q, s.y + (y - s.y) * q + 0.5 + (j % 3) * 0.45, s.z + (z - s.z) * q, 0.34 * (1 - t), 170, 120, 255, 110 * (1 - t) // 1, 0.25)
                end
                fx("streak", s.x, s.y + 1, s.z, 0.16 * (1 - t), 220, 190, 255, 160 * (1 - t) // 1, 0.3, x, y + 1, z)
            end
        elseif s.kind == "infila" then
            -- Sparks drawn in round the hand held up, tighter and tighter; then it bursts.
            local x, y, z = whose(s)
            if x then
                local hx, hy, hz = x + s.x2 * 0.42 + s.z2 * 0.24, y + 1.3, z + s.z2 * 0.42 - s.x2 * 0.24
                local k = math.min(s.t / 0.68, 1)
                if k < 1 then
                    for j = 0, 13 do
                        local o = j * 0.9 + s.t * 11
                        local r = (1 - k) * (0.9 + (j % 3) * 0.25) + 0.1
                        fx("glow", hx + math.cos(o) * r, hy + math.sin(o * 1.3) * r * 0.7, hz + math.sin(o) * r, 0.1 + 0.08 * k, 190, 80, 255, (60 + 180 * k) // 1, 0.4)
                    end
                else
                    local b = (s.t - 0.68) / 0.32
                    fx("glow", hx, hy, hz, 0.5 + 1.4 * b, 225, 150, 255, 230 * (1 - b) // 1, 0.4)
                    fx("ring", x, y + 0.08, z, 2.2, 190, 90, 255, 220, b)
                end
            end
        elseif s.kind == "alza" then
            -- Out of the stone with sparks; and once it is up, light runs along it and bursts at the point.
            local x, y, z = whose(s)
            if x then
                local hx, hz = x - s.z2 * 0.3, z + s.x2 * 0.3
                if s.t > 0.5 and s.t < 1.05 then
                    local k = (s.t - 0.5) / 0.55
                    for j = 0, 9 do
                        fx("glow", hx + s.x2 * 0.7 * (1 - k) + math.cos(j * 2.4) * 0.3, y + 0.9 + k * (0.6 + j * 0.16), hz + s.z2 * 0.7 * (1 - k) + math.sin(j * 2.4) * 0.3, 0.1, 255, 225, 170, 200 * (1 - k) // 1, 0.4)
                    end
                elseif s.t >= 1.05 then
                    local k = (s.t - 1.05) / 0.65
                    local up = math.min(k * 2.5, 1)
                    fx("glow", hx, y + 2.1 + 1.1 * up, hz, 0.35 + 0.5 * k, 255, 240, 210, 230 * (1 - k) // 1, 0.4)
                    if up == 1 then
                        for j = 0, 7 do
                            local a, r = j * math.pi / 4 + 0.3, 1.3 * (k - 0.4) / 0.6
                            fx("streak", hx + s.z2 * math.cos(a) * r * 0.4, y + 3.2 + math.sin(a) * r * 0.4, hz - s.x2 * math.cos(a) * r * 0.4, 0.05 * (1 - k), 255, 225, 170, 220 * (1 - k) // 1, 0.35, hx + s.z2 * math.cos(a) * r, y + 3.2 + math.sin(a) * r, hz - s.x2 * math.cos(a) * r)
                        end
                    end
                    fx("ring", x, y + 0.08, z, 2.6, 255, 215, 160, 170, k)
                end
            end
        elseif s.kind == "graffio" then
            -- Four claws through the air in front of whoever is struck, the way the hand went; and what it does to them.
            local gone = 1 - t
            local rx, rz = -s.z2, s.x2
            local k = math.min(1, t * 3.2)
            for j = -1.5, 1.5 do
                local ux, uy, uz, vx, vy, vz                 -- a claw's way, and what is between one and the next
                if s.how == "side" then ux, uy, uz, vx, vy, vz = rx, 0.25, rz, 0, 0.3, 0
                elseif s.how == "out" then
                    local b = j * 1.2
                    ux, uy, uz, vx, vy, vz = rx * math.cos(b), math.sin(b), rz * math.cos(b), 0, 0, 0
                else
                    local up = if s.how == "up" then 1 else -1
                    ux, uy, uz, vx, vy, vz = rx * 0.35, up, rz * 0.35, rx * 0.3, 0, rz * 0.3
                end
                local ox, oy, oz = s.x - s.x2 * 0.45 + vx * j, s.y + vy * j, s.z - s.z2 * 0.45 + vz * j
                local a, b = -1.15 + 2.3 * math.max(0, t * 1.5 - 0.5), -1.15 + 2.3 * k
                fx("streak", ox + ux * a, oy + uy * a, oz + uz * a, 0.2 * gone, 170, 60, 255, 230 * gone // 1, 0.4, ox + ux * b, oy + uy * b, oz + uz * b)
                fx("streak", ox + ux * a, oy + uy * a, oz + uz * a, 0.08 * gone, 255, 215, 255, 255 * gone // 1, 0.4, ox + ux * b, oy + uy * b, oz + uz * b)
            end
            fx("glow", s.x, s.y, s.z, 0.8 + 1.4 * t, 190, 80, 255, 220 * gone // 1, 0.3)
            fx("sparks", s.x, s.y, s.z, 1.7, 210, 130, 255, 255, t)
            if s.how == "down" then
                fx("ring", s.x, s.y - 1, s.z, 3.2, 190, 90, 255, 255, t)
                fx("smoke", s.x, s.y - 0.7, s.z, 1.3, 90, 60, 120, 170, t)
            elseif s.how == "out" then
                for j = 0, 9 do
                    local b = j * 0.628
                    local r = 0.3 + 1.5 * t
                    fx("glow", s.x + rx * math.cos(b) * r + s.x2 * t * 1.6, s.y + math.sin(b) * r, s.z + rz * math.cos(b) * r + s.z2 * t * 1.6, 0.3, 190, 90, 255, 200 * gone // 1, 0.4)
                end
            end
        elseif s.kind == "mano" then the_hand(s, t)
        elseif s.kind == "lampo" then
            -- The glint that says a blow is coming.
            local x, y, z = core.mob_pos(s.n)
            if x and y and z then
                local k = math.sin(math.min(1, t * 1.2) * math.pi)
                fx("glow", x, y + 2.15, z, 0.15 + 0.6 * k, 255, 70, 60, 255, 0.2)
                fx("glow", x, y + 2.15, z, 0.1 + 0.2 * k, 255, 235, 210, 255, 0.2)
            end
        else
            -- The blade's wake.
            local x, y, z = whose(s)
            local how = SWEEP[s.kind]
            if x and y and z and how and t > 0.2 then
                local k = (t - 0.2) / 0.8
                local a = math.atan2(s.z2, s.x2)
                local gone = 1 - k
                for j = 0, 30 do
                    local q = j / 30
                    if q > k * 1.8 then break end
                    local px, py, pz
                    if how == 7 then
                        local b = q * 6.28
                        px, py, pz = x + s.x2 * math.cos(b) * 1.9, y + 1 + math.sin(b) * 1.9, z + s.z2 * math.cos(b) * 1.9
                    elseif how == 6 then
                        local b = a + q * 6.28
                        px, py, pz = x + math.cos(b) * 2.2, y + 0.3, z + math.sin(b) * 2.2
                    elseif how == 5 then
                        local r = 1 + q * 2.2
                        px, py, pz = x + s.x2 * r, y + 1.15, z + s.z2 * r
                    elseif how >= 3 then
                        local b = if how == 3 then math.rad(120 - q * 140) else math.rad(-50 + q * 150)
                        px, py, pz = x + s.x2 * math.cos(b) * 2, y + 1.1 + math.sin(b) * 1.9, z + s.z2 * math.cos(b) * 2
                    else
                        local b = a + (if how == 2 then q * 6.28 else (q - 0.5) * 2.6 * -how)
                        px, py, pz = x + math.cos(b) * 2.1, y + 1.05 + (q - 0.5) * 0.5, z + math.sin(b) * 2.1
                    end
                    fx("glow", px, py, pz, 0.12 + 0.22 * q, 215, 160, 255, 120 * gone // 1, 0.25)
                end
            end
        end
    end
end)
core.event.on("core:tick", function(ev)
    clock += ev.dt
    run_t += ev.dt
    for i = #sparks, 1, -1 do
        sparks[i].t += ev.dt
        if sparks[i].t >= sparks[i].long then table.remove(sparks, i) end
    end
end)

local CARD = {
    { "WASD, mouse", "muoviti; il mouse gira la visuale" },
    { "Clic, clic, clic", "tre colpi di fila; con la spada anche in aria" },
    { "... con W, S, A o D", "il secondo e il terzo cambiano" },
    { "Maiusc (tieni)", "mira a un nemico;  X  passa a un altro" },
    { "Mira + W + clic", "affondo: rompe la guardia" },
    { "Mira + S + clic", "montante (tieni: sali con lui)" },
    { "In aria, S + clic", "campana a morto, di schianto" },
    { "Spazio", "salto; di nuovo in aria: doppio salto" },
    { "Ctrl", "scatto, anche in aria" },
    { "Mira + A, D, S + spazio", "schivata" },
    { "Clic destro (tieni)", "lancia lumi da lontano" },
    { "G", "provoca" },
    { "C, con W S A D", "guanto demoniaco (quando lo trovi)" },
}
core.hud.pass("cimitero:regia", 40, function()
    frame()
    if not on then return end
    missioni.hidden = card > 0.01 or opening > 0 or scene or rovescio.on       -- they would be one over the other
    if card > 0.01 and opening <= 0 and not rovescio.on then
        local a = math.clamp(card * 1.5, 0, 1)
        local w = math.max(core.hud.aspect(), 0.1)
        core.hud.rect(0.03 + 0.48 / w, 0.475, 1.02, 0.54, 8, 5, 14, 170 * a // 1)
        for i, c in CARD do
            core.hud.text(0.03 + 0.01 / w, 0.215 + i * 0.038, c[1], 0.024, 0, 255, 190, 120, 255 * a // 1)
            core.hud.text(0.03 + 0.37 / w, 0.215 + i * 0.038, c[2], 0.022, 0, 235, 228, 245, 255 * a // 1)
        end
    end
    if run_t < 1.6 then
        local w = math.max(core.hud.aspect(), 0.1)
        local a = math.clamp((1.6 - run_t) * 3, 0, 1)
        for i, m in run do
            local last_one = i == #run
            local size = if last_one then 0.032 + 0.012 * math.max(0, 1 - run_t * 6) else 0.026
            core.hud.text(1 - 0.05 / w, 0.47 + i * 0.036, m[2], size, 2, if last_one then 255 else 200, if last_one then 235 else 185, if last_one then 200 else 225, 255 * a // 1)
            if m[1] ~= "" then core.hud.text(1 - 0.30 / w, 0.47 + i * 0.036, m[1], 0.026, 2, 255, 180, 100, 255 * a // 1) end
        end
    end
    if dodge > 0 then
        core.hud.text(0.5, 0.30, "Schivata", 0.05, 1, 200, 230, 255, 255 * math.min(1, dodge * 2) // 1)
    end
end)

return nil
