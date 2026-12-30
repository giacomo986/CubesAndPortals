--!strict
-- Whoever goes round the loop the wrong way for most of a lap meets somebody
-- who does too (mods/miccia, pista.luau), in the bay before the line. Lap or
-- no lap: a gate is crossed the wrong way as if it were not there, so how far
-- round is told here from the angle about the loop's middle.
local M = {}
local MID, BAY = 64, { 30.5, 20, 13.5 }
local ENOUGH = 0.6 * 2 * math.pi
local told: { [number]: { at: number, wrong: number } } = {}

-- In a world without mods/miccia there is no such event.
local function stage(p: number)
    pcall(function() core.event.emit("miccia:stage", { player = p, x = BAY[1], y = BAY[2], z = BAY[3], dx = 0, dz = 1, far = false }) end)
end
function M.step(p: number, x: number, z: number)
    local dx, dz = x - MID, z - MID
    local far = math.sqrt(dx * dx + dz * dz)
    local now = math.atan2(dz, dx)
    local s = told[p]
    if s == nil or far < 30 or far > 72 then
        told[p] = { at = now, wrong = 0 }
        return
    end
    local by = (now - s.at + math.pi) % (2 * math.pi) - math.pi
    s.at = now
    -- The right way is the angle growing; a little of it undoes as much, a lot of it all.
    s.wrong = math.max(0, s.wrong - by)
    if s.wrong > ENOUGH then stage(p) end
end
function M.gone(p: number) told[p] = nil end
-- /miccia here: beside the bay, and as if they had been round.
function M.where(p: number)
    core.player_place(p, BAY[1], BAY[2], BAY[3] + 7, 0, 0, -1)
    stage(p)
end
core.event.on("core:world_ready", function()
    pcall(function() core.event.on("miccia:where", function(ev) M.where(ev.player) end) end)
end)
return M
