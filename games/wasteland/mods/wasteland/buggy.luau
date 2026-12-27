--!strict
-- The buggy the mechanic puts together (invitati.luau gives it): one for each
-- player, driven with the engine's own chassis (core.body_drive). One key gets
-- in and out; left where it was got out of, it waits there, and by the
-- mechanic's yard when the world opens again. corsa.luau is the player's half.
local L = require("./layout")
local C = require("./cose")
local W = require("./banda")
local M = {}
local BUGGY = core.register_model("wasteland:buggy", "buggy.gltf")
core.register_model("wasteland:buggy_fermo", "buggy_fermo.gltf")
M.TOP, M.BACK = 21, 7
type Parked = { x: number, y: number, z: number, yaw: number }
type Driver = { t: number, idle: number, drive: number, x: number, z: number, v: number, top: number }
M.driving = {} :: { [number]: Driver }
local parked: { [number]: Parked } = {}
local NEAR = 4
-- Asked before anybody gets out: the chase has somebody tied to it.
M.held = function(_: number): boolean return false end :: (number) -> boolean

function M.given(): boolean return core.storage_get("buggy") == "1" end
function M.gives() core.storage_set("buggy", "1") end

local function speeds(p: number, top: number, turn: number)
    core.body_movement(p, M.BACK, top, 0, 8, -25, 12)
    core.body_drive(p, 13, 30, turn, 0.6, 1.7, 2.4)
end
-- How fast that player's goes now, and how it steers: tied to something heavy, less.
function M.pulls(p: number, top: number?, turn: number?)
    local d = M.driving[p]
    if d == nil or d.top == (top or M.TOP) then return end
    d.top = top or M.TOP
    speeds(p, d.top, turn or 2.5)
end
-- Stands still, whatever is pressed, until `pulls`: there is something to look at.
function M.stays(p: number)
    local d = M.driving[p]
    if d == nil then return end
    d.top = 0
    core.body_movement(p, 0.01, 0.01, 0, 8, -25, 12)
    core.body_drive(p, 13, 60, 0.01, 0.6, 1.7, 2.4)
end
function M.gets_in(p: number, at: Parked?)
    if M.driving[p] then return end
    local a = at or parked[p]
    if a == nil then return end
    parked[p] = nil
    C.drop("buggy" .. p)
    local x, _, z = core.player_pos(p)
    M.driving[p] = { t = 0, idle = core.sound_loop("wasteland:buggy_minimo", a.x, a.y, a.z, 30, 0.5), drive = core.sound_loop("wasteland:buggy_corre", a.x, a.y, a.z, 45, 0),
                     x = x or a.x, z = z or a.z, v = 0, top = M.TOP }
    speeds(p, M.TOP, 2.5)
    core.body_model(p, BUGGY)
    core.player_place(p, a.x, a.y, a.z, -math.sin(a.yaw), 0, -math.cos(a.yaw))
    core.net.send(p, "buggy\t1")
    core.play_sound("wasteland:buggy_parte", a.x, a.y + 0.6, a.z)
end
local function quiet(d: Driver)
    core.sound_loop_stop(d.idle)
    core.sound_loop_stop(d.drive)
end
function M.gets_out(p: number, leave: Parked?)
    local d = M.driving[p]
    if d == nil then return end
    quiet(d)
    M.driving[p] = nil
    core.body_drive(p, 0, 0, 0, 0, 0.6, 0)
    core.body_movement(p)
    core.body_model(p, core.model_id("robot:robot"))
    core.net.send(p, "buggy\t0")
    local x, y, z = core.player_pos(p)
    if leave then parked[p] = leave
    elseif x and y and z then
        local lx, _, lz = core.player_look(p)
        local yaw = math.atan2(-(lx or 0), -(lz or 1))
        -- Got out on the side there is room on.
        for _, s in { -1, 1 } do
            local ax, az = x + math.cos(yaw) * 2 * s, z - math.sin(yaw) * 2 * s
            if W.clear(ax, y, az) then
                parked[p] = { x = x, y = W.floor(x, y, z) or y, z = z, yaw = yaw }
                core.player_place(p, ax, y + 0.1, az, lx or 0, 0, lz or 1)
                return
            end
        end
        parked[p] = { x = x, y = y, z = z, yaw = yaw }
    end
end
-- Said to everybody, and at the end whose buggy it is about: 0, their own; otherwise that player's body, as the machine
-- of who hears it knows it (core.body_spot). A rope is drawn from whoever's it is, and nobody takes another's for theirs.
function M.tells(p: number, text: string)
    local body = core.player_body(p)
    for _, q in core.players() do core.net.send(q, `{text}\t{if q == p then 0 elseif body == 0 then -1 else body}`) end
end
-- The harpoon seen to go from that player's roof to there: "no", it comes back; anything else, it holds.
function M.shot(p: number, tx: number, ty: number, tz: number, hit: string)
    local x, y, z = core.player_pos(p)
    if x == nil or y == nil or z == nil then return end
    M.tells(p, string.format("tiro\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%s", x, y + 1.9, z, tx, ty, tz, hit))
    core.play_sound("wasteland:arpione_spara", x, y + 1.9, z)
end
function M.leaves(p: number, x: number, y: number, z: number, yaw: number) parked[p] = { x = x, y = y, z = z, yaw = yaw } end
-- When something on the wide road is over: everybody who is out there is taken to the little church, `first` before the
-- others, driving or on foot (fallen off, or come to look: it is a long way back). Not who is racing. To the aisle, or
-- to in front of the door; their buggies wait outside. Who they were.
M.elsewhere = function(_: number): boolean return false end :: (number) -> boolean
function M.to_church(first: number, inside: boolean): { number }
    local c, who = L.PLACES.church, { first }
    for _, p in core.players() do
        local _, _, z = core.player_pos(p)
        if p ~= first and z and (M.driving[p] or z > L.OPEN) and not M.elsewhere(p) then table.insert(who, p) end
    end
    for i, p in who do
        local n = i - 1
        local at = { x = c.x + 9 + n * 3, y = L.G + 1, z = c.z - 18, yaw = math.pi }
        if M.driving[p] then M.gets_out(p, at) else parked[p] = at end
        core.heal(p, 100)
        -- Two by two, one row behind the other.
        core.player_place(p, c.x + 0.5 + (if n == 0 then 0 elseif n % 2 == 1 then 0.9 else -0.9), L.G + 1, c.z - (if inside then 1.5 else 13) - (n + 1) // 2 * 1.2, 0, 0, 1)
    end
    return who
end
function M.to_yard(p: number)
    parked[p] = { x = L.BUGGY.x, y = L.G + 1, z = L.BUGGY.z + (p % 4) * 3, yaw = math.pi / 2 }
end

core.event.on("core:net_message", function(ev)
    if ev.text ~= "buggy" then return end
    local p = ev.player :: number
    if not M.given() then return end
    if M.driving[p] then
        if M.held(p) then core.notice(p, "Adesso no: c'è una corda tesa.") else M.gets_out(p) end
        return
    end
    local a = parked[p]
    local x, _, z = core.player_pos(p)
    if a and x and z and (a.x - x) ^ 2 + (a.z - z) ^ 2 < NEAR * NEAR then M.gets_in(p) end
end)
core.event.on("core:died", function(ev)
    local p = ev.player :: number
    local d = M.driving[p]
    if d then M.gets_out(p, { x = d.x, y = L.G + 1, z = d.z, yaw = math.pi }) end
end)

local again = 0
table.insert(W.steps, function(dt: number)
    again += 1
    if again % 10 == 0 then
        -- Who else drives one: their guns are drawn too (corsa.luau).
        for _, q in core.players() do
            local text = "guidano"
            for p in M.driving do if p ~= q then text ..= "\t" .. core.player_body(p) end end
            core.net.send(q, text)
        end
    end
    local here: { [number]: boolean } = {}
    for _, p in core.players() do
        here[p] = true
        local x, y, z = core.player_pos(p)
        if x == nil or y == nil or z == nil then continue end
        local d = M.driving[p]
        if d then
            d.t += dt
            d.v += (math.sqrt((x - d.x) ^ 2 + (z - d.z) ^ 2) / dt - d.v) * 0.25
            d.x, d.z = x, z
            local k = math.clamp(d.v / M.TOP, 0, 1.4)
            core.sound_loop_move(d.idle, x, y + 0.5, z)
            core.sound_loop_move(d.drive, x, y + 0.5, z)
            core.sound_loop_gain(d.idle, 0.45 * (1 - math.min(1, k * 2)))
            core.sound_loop_gain(d.drive, math.min(0.6, k * 1.4))
            core.sound_loop_pitch(d.drive, 0.6 + k * 0.75)
            -- The gate is for walking through.
            if z < L.DOOR_Z + 12 and d.t > 2 and math.abs(x - L.PLACES.gate.x) < 14 then
                M.gets_out(p)
                M.to_yard(p)
                core.notice(p, "Oltre il cancello si va a piedi. Il buggy torna dal Meccanico.")
            end
        elseif M.given() then
            if parked[p] == nil then M.to_yard(p) end
            local a = parked[p]
            C.thing("buggy" .. p, "wasteland:buggy_fermo", a.x, a.y, a.z, a.yaw)
        end
        if again % 10 == 0 then
            local a = parked[p]
            core.net.send(p, if d == nil and a and (a.x - x) ^ 2 + (a.z - z) ^ 2 < NEAR * NEAR then "buggy_qui\t1" else "buggy_qui\t0")
        end
    end
    for p, d in M.driving do
        if not here[p] then
            quiet(d)
            M.driving[p] = nil
        end
    end
    for p in parked do
        if not here[p] then
            parked[p] = nil
            C.drop("buggy" .. p)
        end
    end
end)
return M
