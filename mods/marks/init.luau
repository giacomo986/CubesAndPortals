--!strict
-- marks: a golden sign over the head of whoever has something to say about a
-- quest. An exclamation mark: they have a new one to give. A question mark:
-- they are who the one under way is waiting for.
--
-- Another mod says so, for each player, and says it again at least once a
-- second for as long as it is so (nothing is kept here, so nothing is left
-- hanging over somebody who has gone):
--
--     core.event.emit("marks:mark", { player = p, mob = id, sign = "new", up = 1.9 })
--
-- `sign` is "new" or "next", `up` how high the top of the head is.
local side = core.side()
core.net.open()
local KEEP = 1.6                         -- seconds one is kept without being said again

if side ~= "client" then
    core.register_model("marks:new", "new.gltf")
    core.register_model("marks:next", "next.gltf")
    core.event.define("marks:mark", { fields = { player = "number", mob = "number", sign = "string", up = "number" } })
    type Mark = { sign: string, up: number, at: number }
    local all: { [number]: { [number]: Mark } } = {}
    local now, again = 0.0, 0.0
    core.event.on("marks:mark", function(ev)
        local p, id = ev.player :: number, ev.mob :: number
        if id == 0 then return end
        local mine = all[p] or {}
        all[p] = mine
        mine[id] = { sign = ev.sign :: string, up = ev.up :: number, at = now }
    end)
    core.event.on("core:tick", function(ev)
        now += ev.dt
        again -= ev.dt
        if again > 0 then return end
        again = 0.4
        for p, mine in all do
            local text = "marks"
            for id, m in mine do
                if now - m.at > KEEP then mine[id] = nil else text ..= string.format("\t%d\t%s\t%.2f", id, m.sign, m.up) end
            end
            -- The last word is that there are none.
            if core.player_pos(p) ~= nil then core.net.send(p, text) end
            if next(mine) == nil then all[p] = nil end
        end
    end)
end

if side ~= "server" then
    type Shown = { sign: string, up: number, size: number, on: boolean, heard: number, x: number, y: number, z: number }
    local shown: { [number]: Shown } = {}
    local last = core.render.time()
    local ids: { [string]: number } = {}          -- the models', by their sign: the server's to tell
    local function model(sign: string): number
        if (ids[sign] or 0) == 0 then ids[sign] = core.model_id("marks:" .. sign) end
        return ids[sign]
    end
    core.event.on("core:net_message", function(ev)
        local w = string.split(ev.text :: string, "\t")
        if w[1] ~= "marks" then return end
        for _, s in shown do s.on = false end
        for i = 2, #w - 2, 3 do
            local id = tonumber(w[i]) or 0
            local s = shown[id]
            if s == nil then
                s = { sign = w[i + 1], up = 0, size = 0, on = true, heard = 0, x = 0, y = 0, z = 0 }
                shown[id] = s
            end
            s.on, s.up, s.heard = true, tonumber(w[i + 2]) or 1.9, core.render.time()
            if s.sign ~= w[i + 1] then s.sign, s.size = w[i + 1], 0 end
        end
    end)
    core.render.pass("marks:signs", 60, function()
        local t = core.render.time()
        local dt = math.clamp(t - last, 0, 0.1)
        last = t
        if next(shown) == nil then return end
        local ex, ey, ez = core.render.eye()
        if ex == nil or ey == nil or ez == nil then return end
        for id, s in shown do
            local x, y, z = core.mob_pos(id)
            if x and y and z then s.x, s.y, s.z = x, y, z end
            local on = s.on and x ~= nil and t - s.heard < KEEP * 2
            -- In with a little bounce, out at once.
            s.size = math.clamp(s.size + (if on then dt * 3.2 else -dt * 6), 0, 1)
            if s.size <= 0 and not on then
                shown[id] = nil
                continue
            end
            local dx, dz = ex - s.x, ez - s.z
            local far = math.sqrt(dx * dx + dz * dz)
            if far > 70 then continue end
            local k = s.size
            local pop = k * (1 + 0.9 * (1 - k) * math.sin(k * math.pi))
            -- Larger from afar, so that it is still read there.
            local size = pop * math.clamp(far / 13, 1, 2.6)
            local up = s.y + s.up + 0.28 + math.sin(t * 2.4 + id) * 0.06
            -- Turned to whoever looks, swaying a little.
            core.render.model(model(s.sign), s.x, up, s.z,
                              math.atan2(dx, dz) + math.sin(t * 1.3 + id) * 0.4, size)
        end
    end)
end
