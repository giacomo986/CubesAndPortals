--!strict
-- Out of the crypt a player fights as in the games where a fight is a
-- performance: a run of cuts, a rush, a blow that throws the dead up and the
-- cuts that keep them there, a leap off their heads, a roll through a blow.
--
-- The player's machine says what is pressed and which way (regia.luau), this
-- says what comes of it: who is struck, who flies, where the body goes and what
-- it plays. lottatori.luau is what the struck do about it.
--
--   in regia.luau's words, client to server:
--   duello 0|1            out of the crypt or back in it
--   regia YAW             which way the camera looks, degrees
--   mira 0|1, altro       aiming held or let go; at the next one
--   colpo DIR             the blade; DIR f b l r or - : the stick, seen from the camera
--   su                    the blade still held as the lift ends: go up with them
--   luce                  a light thrown
--   salto DIR             the jump key
--   provoca               the beckoning hand
local D = {}

local SPADA = "cimitero:promessa"
core.register_item(SPADA, 1, "", 1, 4.0, "", 6, "", 0, 0)
core.register_model("cimitero:promessa_held", "promessa_held.gltf")

type Move = { clip: string, long: number, free: number, hits: { number }, damage: number, reach: number, wide: number, high: number,
              step: number, stop: number, name: string }
-- long: the clip; free: when the next may begin; hits: when it cuts; wide: the least cosine it reaches to; stop: how the struck are held.
local MOVES: { [string]: Move } = {
    cut1 = { clip = "duel_cut1", long = 0.5, free = 0.32, hits = { 0.18 }, damage = 4, reach = 2.9, wide = 0.0, high = 2.0, step = 5, stop = 0.45, name = "taglio" },
    cut2 = { clip = "duel_cut2", long = 0.5, free = 0.32, hits = { 0.16 }, damage = 4, reach = 2.9, wide = 0.0, high = 2.0, step = 5, stop = 0.45, name = "rovescio" },
    cut3 = { clip = "duel_cut3", long = 0.74, free = 0.56, hits = { 0.27 }, damage = 9, reach = 3.1, wide = 0.3, high = 2.0, step = 6, stop = 0.8, name = "spaccapietra" },
    thrust = { clip = "duel_thrust", long = 0.6, free = 0.46, hits = { 0.12, 0.2, 0.28, 0.36 }, damage = 7, reach = 2.7, wide = 0.55, high = 2.0, step = 15.5, stop = 0.9, name = "affondo" },
    lift = { clip = "duel_lift", long = 0.6, free = 0.36, hits = { 0.18 }, damage = 4, reach = 3.2, wide = 0.2, high = 2.6, step = 12, stop = 0.5, name = "montante" },
    air1 = { clip = "duel_air1", long = 0.36, free = 0.24, hits = { 0.12 }, damage = 3, reach = 3.2, wide = -0.2, high = 3.0, step = 2, stop = 0.5, name = "volo" },
    air2 = { clip = "duel_air2", long = 0.42, free = 0.28, hits = { 0.08, 0.2 }, damage = 2, reach = 3.2, wide = -1, high = 3.0, step = 2, stop = 0.5, name = "vortice" },
    drop = { clip = "duel_drop", long = 0.9, free = 0.9, hits = {}, damage = 8, reach = 3.4, wide = -1, high = 2.5, step = 0, stop = 1, name = "campana a morto" },
    land = { clip = "duel_land", long = 0.42, free = 0.26, hits = {}, damage = 0, reach = 0, wide = 0, high = 0, step = 0, stop = 0, name = "" },
}

type Duel = {
    on: boolean, yaw: number, aim: boolean, target: number, move: Move?, t: number, done: number, struck: { [number]: boolean },
    fx: number, fz: number, combo: number, since: number, next: string?, clip: string, leave: number, y: number, vy: number,
    ground: boolean, foes: boolean, still: number, jumps: number, cuts: number, safe: number, light: number, saved: number, goes: boolean,
}
local all: { [number]: Duel } = {}
local clock = 0.0

local stile: any, foes: any

local function of(p: number): Duel
    local d = all[p]
    if d == nil then
        local new: Duel = { on = false, yaw = 180, aim = false, target = 0, move = nil, t = 0, done = 0, struck = {}, fx = 0, fz = 1, combo = 0, since = 9,
              next = nil, clip = "", leave = 0, y = 0, vy = 0, ground = true, foes = false, still = 0, jumps = 0, cuts = 0, safe = 0, light = 0,
              saved = 0, goes = false }
        all[p] = new
        return new
    end
    return d
end

local function tell(p: number, text: string) core.net.send(p, text) end
local function plays(p: number, d: Duel, clip: string, seconds: number, faced: boolean?)
    d.clip, d.leave = clip, clock + seconds
    if faced then core.player_clip(p, clip, d.fx, d.fz) else core.player_clip(p, clip) end
end

-- The stick's way in the world, by the camera.
local function way(d: Duel, dir: string): (number, number)
    local a = math.rad(d.yaw)
    local fx, fz = math.sin(a), -math.cos(a)
    if dir == "f" then return fx, fz elseif dir == "b" then return -fx, -fz elseif dir == "r" then return -fz, fx elseif dir == "l" then return fz, -fx end
    return 0, 0
end

-- Whom a blow looks for: the one aimed at, else the nearest about where the stick or the body points.
local function seek(p: number, d: Duel, x: number, y: number, z: number, r: number, lx: number, lz: number, least: number): number
    if d.target ~= 0 then
        local tx, _, tz = core.mob_pos(d.target)
        if tx and (tx - x) ^ 2 + (tz :: number - z) ^ 2 < 24 * 24 then return d.target end
    end
    local best, score = 0, -math.huge
    for _, id in core.mob_ids(x, y, z, r, true) do
        if not foes.fights(id) then continue end
        local mx, _, mz = core.mob_pos(id)
        if mx == nil then continue end
        local dx, dz = mx - x, mz :: number - z
        local far = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
        local c = (dx * lx + dz * lz) / far
        if c >= least and c * 3 - far > score then best, score = id, c * 3 - far end
    end
    return best
end

local function face(p: number, d: Duel, id: number, x: number, z: number, lx: number, lz: number)
    local tx, _, tz = core.mob_pos(id)
    if id ~= 0 and tx then lx, lz = tx - x, tz :: number - z end
    local l = math.sqrt(lx * lx + lz * lz)
    if l > 0.01 then d.fx, d.fz = lx / l, lz / l end
end

local function sound(name: string, x: number, y: number, z: number) core.play_sound("cimitero:" .. name, x, y, z) end

local function begin(p: number, d: Duel, which: string, x: number, y: number, z: number)
    local m = MOVES[which]
    d.move, d.t, d.done, d.struck, d.next, d.goes = m, 0, 0, {}, nil, false
    plays(p, d, m.clip, m.long, true)
    core.player_factors(p, 0.25, 1, 1, 1, "duello")
    if which ~= "land" then sound(if which == "cut3" or which == "drop" then "spada_forte" else "spada", x, y + 1, z) end
    tell(0, string.format("scia\t%d\t%s\t%.3f\t%.3f", p, which, d.fx, d.fz))
    if m.step > 0 then
        -- Up to whom it is for and not through them.
        local tx, _, tz = core.mob_pos(d.target)
        local s = m.step
        if tx then s = math.clamp((math.sqrt((tx - x) ^ 2 + (tz :: number - z) ^ 2) - 1.5) * (if which == "thrust" then 4 else 7), 0, m.step) end
        if d.ground then
            if s > 0.3 then core.player_launch(p, d.fx * s, 0, d.fz * s, 0.5) end
        else
            core.player_launch(p, d.fx * s, 3.0, d.fz * s, 0.6)     -- held up by its own cuts
        end
    end
end

local function blow(p: number, d: Duel, dir: string)
    local x, y, z = core.player_pos(p)
    if x == nil then return end
    if core.held_item(p) == "" then
        core.notice(p, "Ti serve una lama in mano. La Promessa è nella cripta, sull'altare.")
        return
    end
    local lx, lz = way(d, dir)
    if lx == 0 and lz == 0 then
        local a, _, c = core.player_look(p)
        lx, lz = a or 0, c or 1
    end
    if not d.aim then d.target = 0 end
    local id = seek(p, d, x, y, z, 7, lx, lz, 0.1)
    local kept = d.target
    if kept == 0 then d.target = id end
    face(p, d, id, x, z, lx, lz)
    if d.ground then
        d.cuts = 0
        if d.aim and dir == "f" then begin(p, d, "thrust", x, y, z)
        elseif d.aim and dir == "b" then begin(p, d, "lift", x, y, z)
        else
            d.combo = if d.since < 0.7 then d.combo % 3 + 1 else 1
            begin(p, d, "cut" .. d.combo, x, y, z)
        end
    elseif d.aim and dir == "b" or d.cuts >= 4 then
        begin(p, d, "drop", x, y, z)
        core.player_launch(p, 0, -15, 0, 1.5)
    else
        d.cuts += 1
        begin(p, d, if d.cuts % 2 == 1 then "air1" else "air2", x, y, z)
    end
    d.target = kept
end

local function cut(p: number, d: Duel, m: Move, x: number, y: number, z: number)
    local any = false
    for _, id in core.mob_ids(x, y, z, m.reach + 2, true) do
        if d.struck[id] or not foes.fights(id) then continue end
        local mx, my, mz = core.mob_pos(id)
        if mx == nil or my == nil or mz == nil then continue end
        local dx, dz = mx - x, mz - z
        local far = math.sqrt(dx * dx + dz * dz)
        if far > m.reach or math.abs(my - y) > m.high then continue end
        if far > 0.6 and (dx * d.fx + dz * d.fz) / far < m.wide then continue end
        if m.clip ~= "duel_air2" then d.struck[id] = true end
        local full, guarded = foes.struck(id, m, d.fx, d.fz, p)
        if full < 0 then continue end
        any = true
        local r = if full > 0 then core.mob_hurt(id, full, x, z) else 1
        foes.thrown(id)
        tell(0, string.format("urto\t%.2f\t%.2f\t%.2f\t%d", mx, my + 1.1, mz, if guarded then 1 else 0))
        sound(if guarded then "parata" else "colpo", mx, my + 1, mz)
        if not guarded then stile.hit(p, m.name, id, r == 2) end
    end
    if any then tell(p, `scossa\t{if m.damage > 6 then 3 else 1}`) end
end

local function light(p: number, d: Duel)
    if clock < d.light then return end
    local x, y, z = core.player_pos(p)
    if x == nil then return end
    d.light = clock + 0.17
    local lx, lz = way(d, "f")
    if not d.aim then
        local a, _, c = core.player_look(p)
        lx, lz = a or lx, c or lz
    end
    local id = seek(p, d, x, y, z, 20, lx, lz, 0.35)
    if id == 0 and not d.aim then id = seek(p, d, x, y, z, 14, lx, lz, -1) end
    if id == 0 then
        -- Somebody to talk to is by: the click was for them.
        for _, o in core.mob_ids(x, y, z, 6, true) do if stile.spared[o] then return end end
    end
    local ex, ey, ez = x + lx * 14, y + 1.4, z + lz * 14
    if id ~= 0 then
        local mx, my, mz = core.mob_pos(id)
        if mx and my and mz then ex, ey, ez = mx, my + 1, mz end
    end
    local dx, dy, dz = ex - x, ey - y - 1.4, ez - z
    local far = math.max(math.sqrt(dx * dx + dy * dy + dz * dz), 0.01)
    local _, _, _, wall = core.raycast(x, y + 1.4, z, dx / far, dy / far, dz / far, far)
    if wall ~= nil and wall < far - 0.8 then
        id = 0
        ex, ey, ez = x + dx / far * wall, y + 1.4 + dy / far * wall, z + dz / far * wall
    end
    if d.move == nil then
        d.fx, d.fz = dx / far, dz / far
        plays(p, d, "duel_shots", 0.3, true)
    end
    if not d.ground and d.vy < 0 then core.player_launch(p, 0, 0.8, 0, 0.4, false) end
    sound("lume", x, y + 1.4, z)
    tell(0, string.format("lume\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f", x + lx * 0.5, y + 1.4, z + lz * 0.5, ex, ey, ez))
    if id ~= 0 and foes.shut(id, p) then
        tell(0, string.format("urto\t%.2f\t%.2f\t%.2f\t1", ex, ey, ez))
    elseif id ~= 0 then
        foes.grazed(id)
        local r = core.mob_hurt(id, 1, x, z)
        foes.thrown(id)
        stile.hit(p, "lumi", id, r == 2)
    end
end

local function jump(p: number, d: Duel, dir: string)
    local x, y, z = core.player_pos(p)
    if x == nil then return end
    if d.ground then
        if d.aim and dir ~= "-" and dir ~= "f" then
            -- The roll: nobody touches who is in it.
            local wx, wz = way(d, dir)
            face(p, d, d.target, x, z, d.fx, d.fz)
            d.move, d.next = nil, nil
            d.safe = clock + 0.42
            if dir == "b" then
                plays(p, d, "backflip", 0.55, true)
                core.player_launch(p, wx * 9, 6, wz * 9, 1)
            else
                plays(p, d, if dir == "r" then "duel_roll_r" else "duel_roll_l", 0.5, true)
                core.player_launch(p, wx * 11, 0, wz * 11, 0.8)
            end
            core.player_factors(p, 1, 1, 1, 1, "duello")
            return
        end
        local wx, wz = way(d, dir)
        d.move, d.next = nil, nil
        core.player_factors(p, 1, 1, 1, 1, "duello")
        if d.clip ~= "duel_guard" then d.leave = 0 end
        core.player_launch(p, wx * 6, 9.2, wz * 6, 1.2)
        d.jumps = 0
        return
    end
    -- In the air: off somebody, if there is somebody; else once off nothing at all.
    for _, id in core.mob_ids(x, y, z, 3, true) do
        local mx, my, mz = core.mob_pos(id)
        if mx and my and mz and foes.fights(id) and (mx - x) ^ 2 + (mz - z) ^ 2 < 1.9 ^ 2 and my < y + 1.2 then
            d.move, d.jumps, d.cuts = nil, 0, 0
            face(p, d, id, x, z, d.fx, d.fz)
            plays(p, d, "duel_step", 0.36, true)
            local wx, wz = way(d, dir)
            core.player_launch(p, wx * 4, 9.5, wz * 4, 1.2)
            foes.stepped(id)
            sound("passo", x, y, z)
            stile.gain(p, 4)
            tell(0, string.format("anello\t%.2f\t%.2f\t%.2f", mx, my + 1.6, mz))
            return
        end
    end
    if d.jumps < 1 then
        d.jumps += 1
        d.move, d.cuts = nil, 0
        local wx, wz = way(d, dir)
        core.player_launch(p, wx * 6.5, 8.8, wz * 6.5, 1.2)
        sound("salto", x, y, z)
        tell(0, string.format("anello\t%.2f\t%.2f\t%.2f", x, y, z))
    end
end

-- A blow of theirs that reaches a player: false when it went through a roll.
function D.reaches(p: number, damage: number, fx: number, fz: number): boolean
    local d = of(p)
    if d.on and clock < d.safe then
        if clock - d.saved > 0.4 then
            d.saved = clock
            stile.gain(p, 12)
            tell(p, "schivata")
        end
        return false
    end
    core.damage(p, damage)
    stile.struck(p)
    if d.on then
        d.move, d.next, d.combo = nil, nil, 0
        d.fx, d.fz = -fx, -fz
        plays(p, d, "duel_hurt", 0.36, true)
        core.player_launch(p, fx * 5, 1.5, fz * 5, 0.5)
        tell(p, "scossa\t3")
    end
    return true
end
function D.on(p: number): boolean return of(p).on end
function D.yaw(p: number): number return of(p).yaw end

local function begin_duel(p: number, d: Duel, on: boolean)
    if d.on == on then return end
    d.on = on
    d.move, d.aim, d.target, d.next, d.clip = nil, false, 0, nil, ""
    core.player_clip(p, "")
    core.player_factors(p, 1, 1, 1, 1, "duello")
    if on then core.body_movement(p, 6.4, 6.4) else core.body_movement(p, 4.3, 5.6) end
end

local function heard(p: number, w: { string })
    local d = of(p)
    if w[1] == "duello" then
        -- Whoever comes out without the blade did not see it: it is theirs all the same.
        local L = require("./layout")
        local x, _, z = core.player_pos(p)
        local at_door = x ~= nil and math.abs(x - L.AX - 0.5) < 4 and math.abs(z :: number - L.PORTA_Z) < 6
        if w[2] == "1" and at_door and core.bag_count(p, SPADA) == 0 then core.give_item(p, SPADA, 1) end
        return begin_duel(p, d, w[2] == "1")
    end
    if not d.on then return end
    local dir = if w[2] and #w[2] == 1 then w[2] else "-"
    if w[1] == "regia" then
        d.yaw = math.clamp(tonumber(w[2]) or 180, -720, 720)
    elseif w[1] == "mira" then
        d.aim = w[2] == "1"
        d.target = 0
        if d.aim then
            local x, y, z = core.player_pos(p)
            local lx, lz = way(d, "f")
            if x then d.target = seek(p, d, x, y, z, 20, lx, lz, 0.2) end
            if x and d.target == 0 then d.target = seek(p, d, x, y, z, 14, lx, lz, -1) end
        end
        tell(p, `mira\t{d.target}`)
    elseif w[1] == "altro" then
        local x, y, z = core.player_pos(p)
        if x == nil or not d.aim then return end
        local list, first = {} :: { number }, 0
        for _, id in core.mob_ids(x, y, z, 20, true) do if foes.fights(id) then table.insert(list, id) end end
        for i, id in list do if id == d.target then first = i end end
        if #list > 0 then d.target = list[first % #list + 1] end
        tell(p, `mira\t{d.target}`)
    elseif w[1] == "colpo" then
        if d.move and d.t < d.move.free or clock < d.safe - 0.1 then d.next = dir else blow(p, d, dir) end
    elseif w[1] == "su" then
        if d.move == MOVES.lift and d.ground then
            d.goes = true
            core.player_launch(p, d.fx * 0.5, 9.4, d.fz * 0.5, 1.4)
        end
    elseif w[1] == "luce" then light(p, d)
    elseif w[1] == "salto" then jump(p, d, dir)
    elseif w[1] == "provoca" and d.move == nil and d.ground and d.clip ~= "duel_taunt" then
        local x, y, z = core.player_pos(p)
        local a, _, c = core.player_look(p)
        d.fx, d.fz = a or d.fx, c or d.fz
        plays(p, d, "duel_taunt", 1.1, true)
        if x and y and z then
            stile.taunt(p, foes.taunted(x, y, z))
            sound("rintocco", x, y + 2, z)
        end
    end
end

core.event.on("core:net_message", function(ev) heard(ev.player :: number, string.split(ev.text :: string, "\t")) end)
core.event.on("core:died", function(ev)
    local d = all[ev.player :: number]
    -- Still in the fight when they get up: their machine never left it.
    if d and d.on then
        begin_duel(ev.player :: number, d, false)
        begin_duel(ev.player :: number, d, true)
    end
end)

local function step(p: number, d: Duel, dt: number)
    local x, y, z = core.player_pos(p)
    if x == nil then
        all[p] = nil
        return
    end
    d.vy = (y - d.y) / math.max(dt, 0.001)
    d.y = y
    d.still = if math.abs(d.vy) < 0.3 then d.still + dt else 0
    local under = core.get_block(x // 1, (y - 0.15) // 1, z // 1)
    local was = d.ground
    d.ground = math.abs(d.vy) < 3.2 and (under ~= nil and core.node_solid(under) or d.still > 0.12)
    if not d.on then return end
    d.t += dt
    d.since += dt
    if d.ground and not was then
        d.jumps, d.cuts = 0, 0
        if d.move == MOVES.drop then
            begin(p, d, "land", x, y, z)
            cut(p, d, MOVES.drop, x, y, z)
            sound("spada_forte", x, y, z)
            tell(0, string.format("botto\t%.2f\t%.2f\t%.2f", x, y, z))
            tell(p, "scossa\t4")
        elseif d.move and (d.move == MOVES.air1 or d.move == MOVES.air2) then
            d.move, d.leave = nil, 0
        end
    end
    local m = d.move
    if m then
        while d.done < #m.hits and d.t >= m.hits[d.done + 1] do
            d.done += 1
            cut(p, d, m, x, y, z)
        end
        if d.t >= m.free and d.next then
            local dir = d.next
            d.move, d.next, d.since = nil, nil, 0
            return blow(p, d, dir)
        end
        if d.t >= m.long then
            d.move, d.since = nil, 0
            core.player_factors(p, 1, 1, 1, 1, "duello")
        end
    elseif d.next and clock >= d.safe - 0.1 then
        local dir = d.next
        d.next = nil
        return blow(p, d, dir)
    end
    if d.target ~= 0 and core.mob_life(d.target) == nil then
        d.target = if d.aim then seek(p, d, x, y, z, 16, d.fx, d.fz, -1) else 0
        if core.mob_life(d.target) == nil then d.target = 0 end
        tell(p, `mira\t{d.target}`)
    end
    -- Nothing doing: the blade on the shoulder, eyes on whom it aims at.
    if d.move == nil and clock >= d.leave then
        local clip = if core.held_item(p) == SPADA then "duel_guard" else ""
        local tx = core.mob_pos(d.target)
        if d.target ~= 0 and tx and clip ~= "" then
            face(p, d, d.target, x, z, d.fx, d.fz)
            core.player_clip(p, clip, d.fx, d.fz)
            d.clip = "aims"
        elseif d.clip ~= clip then
            d.clip = clip
            core.player_clip(p, clip)
        end
    end
end

function D.start(the_stile: any, the_foes: any)
    stile, foes = the_stile, the_foes
    -- The blade waits on the altar in the crypt, and goes to whoever comes up to it without one.
    local L = require("./layout")
    local shown, again = false, 0.0
    core.event.on("core:tick", function(ev)
        clock += ev.dt
        for _, p in core.players() do step(p, of(p), ev.dt) end
        again -= ev.dt
        if again > 0 then return end
        again = 0.3
        for _, p in core.players() do
            local d = of(p)
            local near = d.on and foes.count(p, 12) > 0
            if near ~= d.foes then
                d.foes = near
                tell(p, if near then "vicini\t1" else "vicini\t0")
            end
        end
        local ax, ay, az = L.ALTARE.x, L.ALTARE.y, L.ALTARE.z
        for _, p in core.players() do
            local x, y, z = core.player_pos(p)
            if x == nil or (x - ax - 0.5) ^ 2 + (z - az - 0.5) ^ 2 > 30 * 30 then continue end
            if not shown then shown = core.show_item(ax, ay + 1, az, core.item_id(SPADA)) end
            if (x - ax - 0.5) ^ 2 + (z - az - 0.5) ^ 2 < 2.6 ^ 2 and math.abs(y - ay) < 3 and core.bag_count(p, SPADA) == 0 then
                if core.give_item(p, SPADA, 1) > 0 then
                    core.play_sound("cimitero:spada_forte", x, y + 1, z)
                    core.notice(p, "La Promessa. Sul filo c'è inciso: «finché morte non ci riunisca».")
                end
            end
        end
    end)
end

return D
