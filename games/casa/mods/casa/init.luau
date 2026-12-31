--!strict
-- The house the bracelet leads to: the only place in all the worlds that is not made of blocks. A sitting room with its
-- kitchen, 9 metres by 6, one node a metre. What is seen are models that bring their own light (SkinnedModel::baked,
-- tools/casa); what is touched are blocks nobody sees, cut to the furniture's measure. By the door there is a lever: pulled, it
-- is evening, and nothing breaks.
local L = require("@self/layout")
local MODELS = require("@self/modelli")
local Y0, DOOR, LEVER = L.Y0, L.DOOR, L.LEVER

for _, name in MODELS do core.register_model("casa:" .. name, name .. ".gltf") end
core.register_model("casa:leva_mano", "leva_mano.gltf")
core.register_model("casa:uscio", "uscio.gltf")

if core.side() ~= "client" then
    core.net.open()
    core.mapgen_core(false)
    core.mapgen_only("casa")
    core.world_sky(120, 150, 190)
    core.register_mapgen("casa:stanza", function(ctx)
        for _, c in L.cells do
            if c[1] >= ctx.min_x and c[1] <= ctx.max_x and c[3] >= ctx.min_z and c[3] <= ctx.max_z then
                core.set_block(c[1], c[2], c[3], c[4])
            end
        end
    end)
    core.event.on("core:pre_break", function(ev) ev.cancel = true end)
    core.event.on("core:pre_place", function(ev) ev.cancel = true end)

    local evening = core.storage_get("sera") == "1"
    local shut = true                           -- the outer door: there is nowhere to go through it
    local function tells(p: number) core.net.send(p, (if evening then "sera" else "giorno") .. (if shut then "\tchiusa" else "")) end
    local function closes(on: boolean)
        shut = on
        for up = 0, 1 do core.set_block(7, Y0 + up, -7, if on then L.SHUT else 0) end
        tells(0)
    end
    local first = true
    local pulled: { [number]: boolean } = {}
    core.event.on("core:used", function(ev)
        if ev.x ~= LEVER[1] or ev.y ~= LEVER[2] + Y0 or ev.z ~= LEVER[3] then return end
        ev.cancel = true
        evening = not evening
        core.storage_set("sera", if evening then "1" else "0")
        core.play_sound("casa:leva", 6.75, Y0 + 1.16, -5.95)
        tells(0)
        if not pulled[ev.player] then
            pulled[ev.player] = true
            core.notice(ev.player, "Una leva. Questa si può abbassare.")
        end
    end)

    local said, polled, gone = false, 0.0, 0.0
    local known: { [number]: boolean } = {}
    core.event.on("core:tick", function(ev)
        if not said then
            for k = 0, 1 do if core.portal_room(k) == "" then core.portal_park(k) end end
            said = true
            core.room_portal_set("door", DOOR[1], Y0 + 1, DOOR[2], 0, 1, 0.5, 1.0, true)      -- flat: on the wall's face
            core.set_day_cycle(false)
            -- What is heard with nobody speaking: the clock over the armchair, the refrigerator.
            core.sound_loop("casa:orologio", 0.1, Y0 + 1.95, -2.35, 7, 0.35)
            core.sound_loop("casa:frigo", 8.7, Y0 + 0.9, -3.75, 5, 0.16)
        end
        polled += ev.dt
        if polled < 0.5 then return end
        -- The bracelet's door has gone: nobody stays shut in, in one's own house least of all, but there is a door to see.
        gone = if string.sub(core.room_portal_state("door"), 1, 6) == "linked" then 0 else gone + polled
        polled = 0.0
        if first or shut ~= (gone > 1.2) then closes(gone > 1.2) end
        first = false
        tells(0)                                    -- to whoever looks in from outside too, who is not among the players
        local now: { [number]: boolean } = {}
        for _, p in core.players() do
            now[p] = true
            local x, y, z = core.player_pos(p)
            if x == nil then continue end
            core.player_fly(p, false)
            if x < -0.5 or x > 9.5 or z < -7.5 or z > 0.8 or y < Y0 - 1 or y > Y0 + 3 then core.player_place(p, 7.5, Y0, -4.6, 0, 0, 1) end
            if not known[p] then core.player_spawn(p, 7.5, Y0, -4.6) end
        end
        known = now
    end)
    -- Shut, it still opens on the plaza.
    local out: { [number]: boolean } = {}
    core.event.on("core:used", function(ev)
        if ev.id ~= L.SHUT then return end
        ev.cancel = true
        if out[ev.player] then
            out[ev.player] = nil
            core.room_send(ev.player, "")
        else
            out[ev.player] = true
            core.notice(ev.player, "La porta adesso non dà da nessuna parte. Ancora il tasto destro: ti riporta in piazza.")
        end
    end)
end

if core.side() ~= "server" then
    local evening, was, shut = false, false, false
    local mix = 0.0
    core.event.on("core:net_message", function(ev)
        if ev.mod ~= "casa" then return end
        evening = string.sub(ev.text, 1, 4) == "sera"
        shut = string.find(ev.text, "chiusa") ~= nil
        if not was then mix = if evening then 1 else 0 end
        was = true
    end)
    core.render.pass("casa:stanza", 10, function()
        mix += ((if evening then 1 else 0) - mix) * 0.22
        if math.abs(mix - (if evening then 1 else 0)) < 0.004 then mix = if evening then 1 else 0 end
        core.world_glow(0.80 - 0.16 * mix, 0.78 - 0.24 * mix, 0.74 - 0.34 * mix)
        for _, name in MODELS do core.render.model(core.model_id("casa:" .. name), 0, Y0, 0, 0, 1, 0, 0, 0, 1, 0, "", 0, "", 0, mix) end
        -- The frame by the desk holds a true mirror: in here one is the only thing made of cubes.
        core.render.mirror(0.0135, Y0 + 1.55, -1.35, -math.pi / 2, 0.544, 0.778)
        -- And while the world outside has still to come, shut too: to whoever is in here, not to who looks in from out there.
        local _, _, _, here = core.render.eye()
        if here and (shut or not core.portal_ready(DOOR[1], Y0 + 1, DOOR[2])) then core.render.model(core.model_id("casa:uscio"), 7.5, Y0, -5.998, 0, 1, 0, 0, 0, 1, 0, "", 0, "", 0, mix) end
        core.render.model(core.model_id("casa:leva_mano"), 6.75, Y0 + 1.16, -6 + 0.02, 0, 1, 0.55 - 1.1 * mix, 0, 0, 1, 0, "", 0, "", 0, mix)
    end)
end
