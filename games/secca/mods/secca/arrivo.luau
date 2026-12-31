--!strict
-- How one comes to the Secca: aboard, between two breaches. The first was torn
-- in the world they left (the add-on morsalto, viaggio.luau) and the way
-- between goes on here from where it was there (passaggio.luau); then Vela
-- screams again, the second breach opens ahead, and out of it, in the mist,
-- comes the ship. All of it is drawn on the player's machine alone: their body
-- stands on the deck where they will find themselves (scene.luau).
-- Drawn by mare.luau, which lends it the ship and the mist.
local L = require("./layout")
local F = require("./forma")
local N = require("./nave")
local W = require("./passaggio")
local M = {}
type Hull = { x: number, y: number, z: number, yaw: number, roll: number, pitch: number, s: number }
export type Kit = {
    ship: (h: Hull, screaming: boolean) -> (), fog: (r: number, g: number, b: number, t: number, top: number, bank: number) -> (),
    far: (x: number, y: number, z: number) -> (), rags: (x: number, y: number, z: number) -> (),
}
-- Where it is drawn: far from the deck and from the fight, which it must not be seen from.
local BETWEEN = { x = 2400, y = 900, z = 2400 }
local OUT = { x = 2400, y = L.DECK.y, z = 1400 }
-- Seconds, from when the server says that they are here.
local SCREAM, OPENS, TORN, THROUGH = 2.4, 2.9, 4.6, 6.2
local SAILS, SHUTS, SHUT, ENDS = 7.4, 4.2, 6.0, 7.2         -- and, from there, in the mist
local AHEAD = 105                                          -- how far ahead of her the second breach shows
local SPEED = 9.5
local LONG = 15                                            -- from her keel's middle to beyond either end
M.t = 0.0                                                  -- since it all began, for what goes by
M.at = -1.0                                                -- since the server said so; before, she only goes on
local said, left = 0, false

local function line(n: number, text: string)
    if said < n then
        said = n
        N.cries(text)
    end
end
local function step(n: number): boolean                    -- once
    if said >= n then return false end
    said = n
    return true
end
function M.begin()
    if M.at < 0 then M.at, said = 0, 0 end
end
-- Enough of it: straight to the deck.
function M.skip()
    if not left and M.at > 0.5 then
        left = true
        N.fades()
    end
end
local function hull(x: number, y: number, z: number, yaw: number, t: number): Hull
    return { x = x, y = y + math.sin(t * 1.1) * 0.5, z = z, yaw = yaw, roll = math.sin(t * 0.9) * 0.05, pitch = math.sin(t * 1.3 + 1) * 0.022, s = 1 }
end

function M.draw(dt: number, kit: Kit)
    M.t += dt
    if M.at >= 0 then M.at += dt elseif M.t > 8 then M.begin() end        -- nobody said: it goes on by itself
    local s = M.at
    for i = 1, 8 do core.mist_shade(i, 0, 0, 0, 0) end
    if s < THROUGH then
        local h = hull(BETWEEN.x, BETWEEN.y, BETWEEN.z, 0, M.t)
        local C = W.MIST
        core.mist(C[1], C[2], C[3], C[4])
        core.mist_beam(0, 0, 0, 0, 0, -1, 9, 0)
        W.camera(BETWEEN.x, BETWEEN.y, BETWEEN.z, 0, W.STAYS)
        kit.ship(h, s > SCREAM)
        W.draw(BETWEEN.x, BETWEEN.y, BETWEEN.z, 0, M.t, 1)
        if s < 0 then return end
        if s < 0.45 then N.white = math.max(N.white, 0.55 * (1 - s / 0.45)) end
        if s > 0.3 then line(1, "Vela: «Qui fra un mondo e l'altro non c'è niente. Non sporgetevi.»") end
        if s > SCREAM and step(2) then core.net.send(0, "strilla") end
        if s > OPENS then
            -- It comes at her, faster and faster.
            local q = (s - OPENS) / (THROUGH - OPENS)
            local a = AHEAD * (1 - q * q) + 2
            local t = if s < TORN then 0.483 * (s - OPENS) / (TORN - OPENS) else 0.483 + 0.2 * (s - TORN) / (THROUGH - TORN)
            W.breach(BETWEEN.x, BETWEEN.y + 7, BETWEEN.z - a, 0, 1, 17, t, M.t)
        end
        local flash = 1 - (THROUGH - s) / 0.4
        if flash > 0 then N.white = math.max(N.white, flash) end
        return
    end
    -- The other side: the mist, a breach standing in it, and her coming out.
    s -= THROUGH
    if step(3) then
        core.net.send(0, "squarcia")
        core.render.slice(1, OUT.x, OUT.y + 7, OUT.z, 0, 0, 1, 17, W.COLOUR[1], W.COLOUR[2], W.COLOUR[3], 60)
    end
    N.white = math.max(N.white, 1 - s / 0.7)
    kit.fog(0.055, 0.115, 0.13, 0.0075, OUT.y - 4, 0.05)
    local k = math.clamp(s / SAILS, 0, 1)
    local gone = SPEED * SAILS * (k - k * k * k / 3)       -- slowing down to a third
    local z = OUT.z + LONG - gone
    local h = hull(OUT.x, OUT.y, z, 0, M.t)
    kit.ship(h, s < 1.6)
    core.mist_light(7, OUT.x, OUT.y + 7.2, z + 8.8, 17, 0.75, 0.52, 0.26)
    local q = if s < SHUTS then 0.5 + 0.28 * s / SHUTS else 0.8 + 0.2 * (s - SHUTS) / (SHUT - SHUTS)
    if q < 1 then
        W.breach(OUT.x, OUT.y + 7, OUT.z, 0, -1, 17, q, M.t)
        local lit = 1.6 * math.clamp((1 - q) / 0.2, 0, 1)
        core.mist_light(8, OUT.x, OUT.y + 7, OUT.z - 6, 60, 0.35 * lit, 0.9 * lit, 0.82 * lit)
    else core.mist_light(8, OUT.x, OUT.y - 3.5, z, 17, 0.28, 0.6, 0.95) end
    kit.far(OUT.x, OUT.y, OUT.z)
    kit.rags(OUT.x, OUT.y + 0.5, z)
    -- From before her bow, low on the mist; then she goes by, and there is the light she is making for.
    local e = k * k * (3 - 2 * k)
    core.fixed_view(OUT.x + 4 * e, OUT.y + 8, z - 6 - 5 * e, 34 + 12 * e, 180 + 28 - 152 * e, 3 + 6 * e, 62)
    if s > 1.6 and step(4) then N.names("La Secca") end
    if s > 3.2 then line(5, "Vela: «Eccoci. Piano, adesso. E nessuno risponda alle voci.»") end
    if s > ENDS then M.skip() end
end
-- It is over, however it ended: nothing of it stays.
function M.ends()
    core.render.slice(1)
    core.mist_light(7, 0, 0, 0, 0)
    core.mist_light(8, 0, 0, 0, 0)
end
return M
