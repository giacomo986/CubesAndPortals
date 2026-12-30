--!strict
-- wedding: the bride and the groom of the story, married at last (docs/SPOSI_E_ORCO.it.md, "I due finali").
-- Once the last enemy is beaten (mods/pact) there are chairs out in the sandbox, near where one is born, and
-- the guests wait. The feast begins when a player comes up the aisle, and is the same for everybody
-- there; Death always grants it. Then the souls put right decide: enough of them and the two stay, there
-- by the arch; if not she takes them along, together, and leaves what was theirs.
--
-- This half keeps the place and the time; festa.luau, on a player's machine, has who says and does what.
if core.side() == "client" then
    require("@self/festa")
    return
end
if core.room() ~= "" and core.room() ~= "sandbox" then return end   -- the pocket halls and the homes have these mods too
core.net.open()
local S = require("@self/tempi")
for _, name in { "sposa", "tobia", "morte", "vela", "pepe", "bruno", "dado", "camice" } do core.register_model("wedding:" .. name, name .. ".gltf") end
-- Who dances, as skeletons that the bodies above wear (tools/make_nozze_clips.py).
for _, who in { "sposa", "tobia", "vela", "pepe", "bruno" } do core.register_model("wedding:ballo_" .. who, `ballo_{who}.gltf`) end
core.register_model("wedding:falce", "falce_held.gltf")
core.register_model("wedding:bomba", "bomb_held.gltf")
for _, who in { "lisandra", "tobia", "vela", "pepe", "bruno" } do
    for _, l in { "plain", "happy", "sad", "shut" } do core.register_model(`wedding:{who}_eyes_{l}`, `{who}_eyes_{l}.gltf`) end
    for _, l in { "plain", "happy", "sad", "open" } do core.register_model(`wedding:{who}_mouth_{l}`, `{who}_mouth_{l}.gltf`) end
end

local HALF, FRONT, BACK = 6, -8, 10         -- the room it wants: to either side, past the arch, down the aisle
local state, fate = "", ""                  -- as mods/pact has them
local brought = false                       -- by /nozze orco, whatever he is to the village
local ogre = false                          -- the dancing ogre was forgiven (mods/ogre): he comes too
core.event.on("ogre:stands", function(ev) if not brought then ogre = ev.state == "forgiven" end end)
local forced = false                        -- /nozze: tried out, and nothing kept
core.event.define("wedding:stands", { fields = { x = "number", z = "number" }, cancellable = false })   -- where, for who wants room of their own (mods/miccia)
local at: { number }? = nil                 -- the middle of it, on the ground
local t = -1.0                              -- since the feast began
local calm = 0.0
local rung: { [number]: boolean } = {}

-- ------------------------------------------------ where
-- Flat, clear and nobody's: how many columns are not, up to `most`.
local function bad(x: number, y: number, z: number, most: number): number
    local n = 0
    for dz = FRONT, BACK do
        for dx = -HALF, HALF do
            local floor = core.get_block(x + dx, y - 1, z + dz)
            if floor == nil then return 999 end
            local wrong = not core.node_solid(floor)
            for up = 0, 4 do
                if wrong then break end
                wrong = core.get_block(x + dx, y + up, z + dz) ~= 0
            end
            if wrong then
                n += 1
                if n > most then return n end
            end
        end
    end
    return n
end
local look: { { number } } = {}             -- the places still to be looked at, the nearest last
local best, best_n = nil :: { number }?, 60
local function looks()
    local sx, sy, sz = core.world_spawn()
    if sx == nil then return end
    look, best, best_n = {}, nil, 60
    for dx = -48, 48, 3 do
        for dz = -48, 48, 3 do
            local d = math.sqrt(dx * dx + dz * dz)
            if d >= 11 and d <= 48 then table.insert(look, { math.floor(sx) + dx, math.floor(sy), math.floor(sz) + dz, d }) end
        end
    end
    table.sort(look, function(a: { number }, b: { number }) return a[4] > b[4] end)
end
local function keeps(p: { number }?)
    if p == nil then return end
    at = p
    core.log(string.format("wedding: the chairs are at %d %d %d", p[1], p[2], p[3]))
    if not forced then core.storage_set("posto", table.concat({ tostring(p[1]), tostring(p[2]), tostring(p[3]) }, " ")) end
end
local function finds()
    for _ = 1, 6 do
        local p = table.remove(look)
        if p == nil then
            if best then keeps(best) else calm = 20 end
            return
        end
        -- The ground there, a little above the spawn's or below.
        for up = 4, -6, -1 do
            local y = p[2] + up
            local floor, over = core.get_block(p[1], y - 1, p[3]), core.get_block(p[1], y, p[3])
            if floor and over == 0 and core.node_solid(floor) then
                local n = bad(p[1], y, p[3], best_n)
                if n == 0 then
                    look = {}
                    keeps({ p[1], y, p[3] })
                    return
                elseif n < best_n then best, best_n = { p[1], y, p[3] }, n end
                break
            end
        end
    end
end

-- ------------------------------------------------ when
local function tells(p: number)
    local a = at
    if a == nil or state == "" then
        core.net.send(p, "via")
        return
    end
    core.net.send(p, string.format("festa\t%d\t%d\t%d\t%s\t%s\t%.2f\t%d", a[1], a[2], a[3], state, fate, t, if ogre then 1 else 0))
end
local function sound(name: string)
    if at then core.play_sound("wedding:" .. name, at[1] + 0.5, at[2] + 3, at[3]) end
end
local function near(r: number): { number }
    local list = {}
    if at then
        for _, p in core.players() do
            local x, y, z = core.player_pos(p)
            if x and math.abs(y - at[2]) < 8 and (x - at[1]) ^ 2 + (z - at[3] - 2) ^ 2 < r * r then table.insert(list, p) end
        end
    end
    return list
end
core.event.on("pact:count", function(ev)
    if forced then return end
    if ev.state ~= state and ev.state == "won" then
        t = -1
        calm = 0
    end
    state, fate = ev.state, ev.fate
end)
local told: { [number]: boolean } = {}
local bell, sweep = 0.0, 0.0
-- For mods/miccia's /evento: tried out, with that player at the end of the aisle as soon as there is one.
local guest: number? = nil
core.event.on("core:world_ready", function()
    pcall(function()
        core.event.on("miccia:shows", function(ev)
            if ev.what ~= "nozze" then return end
            forced, state, fate, t, bell, told, guest = true, "won", "stay", -1, 0, {}, ev.player
        end)
    end)
end)
core.event.on("core:tick", function(ev)
    local dt = ev.dt
    calm -= dt
    if state ~= "" and at == nil and calm <= 0 and #core.players() > 0 then
        if #look == 0 then
            -- Where it was, if there is still room.
            local w = string.split(core.storage_get("posto"), " ")
            local x, y, z = tonumber(w[1]), tonumber(w[2]), tonumber(w[3])
            local n = if x and y and z and not forced then bad(x, y, z, 60) else 999
            if n == 999 and #w == 3 and not forced then calm = 3        -- not loaded yet, or nobody near: again later
            elseif x and y and z and n <= 60 then at = { x, y, z }
            else looks() end
        else finds() end
    end
    if state == "won" and at then
        if guest then
            core.player_place(guest, at[1] + 0.5, at[2], at[3] + 8, 0, 0, -1)
            guest = nil
        end
        if t < 0 then
            bell -= dt
            if bell <= 0 then
                bell = 14
                sound("campana")
                for _, p in core.players() do
                    if not told[p] then
                        told[p] = true
                        core.notice(p, "Una campana, qui vicino. Qualcuno ha messo fuori delle sedie.")
                        local x, y, z = core.player_pos(p)
                        if x then core.event.emit("maps:pin", { player = p, label = "Le nozze", x = at[1], z = at[3], colour = 2 }) end
                    end
                end
            end
            if #near(6.5) > 0 then
                t = 0
                rung = {}
                core.log("wedding: it begins")
            end
        elseif #near(40) > 0 then
            t += dt
            for k, s in S.SOUNDS do
                if t >= s[1] and not rung[k] then
                    rung[k] = true
                    sound(s[2] :: string)
                end
            end
            if t > S.ends(fate) then
                t = -1
                state = "wed"
                core.log(`wedding: over, {fate}`)
                if not forced then core.event.emit("pact:sets", { state = "wed", fate = fate }) end
            end
        end
    end
    sweep -= dt
    if sweep > 0 then return end
    sweep = 0.5
    if at then core.event.emit("wedding:stands", { x = at[1], z = at[3] }) end
    tells(0)
end)

core.command("nozze", "[vivi | via | dopo vivi | dopo via | orco | minuto N | vere] -- the wedding, tried out near the spawn: they stay, or go; dopo: as it is after; orco: with the ogre or without; minuto: on to that second of it; vere: as the story has it", "admin")
core.event.on("core:command", function(ev)
    if ev.name ~= "nozze" then return end
    local w = string.split(ev.args :: string, " ")
    local k = w[#w]
    if ev.args == "vere" then
        brought = false
        forced, state, fate, at, t, calm = false, "", "", nil, -1, 0
        return
    elseif k == "orco" then
        ogre, brought = not ogre, true
        return
    elseif w[1] == "minuto" then
        t = tonumber(k) or t
        return
    elseif k ~= "vivi" and k ~= "via" then
        core.chat(ev.player, "/nozze vivi | via | dopo vivi | dopo via | orco | minuto N | vere")
        return
    end
    forced, state, fate = true, if w[1] == "dopo" then "wed" else "won", if k == "vivi" then "stay" else "go"
    t, bell, told = -1, 0, {}
end)
