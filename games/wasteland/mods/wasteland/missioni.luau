--!strict
-- What there is to do here, kept on the screen's left where the sandbox shows
-- its next goal (mods/goals): the story's next step first, with where it is,
-- then what else has been begun. J opens the whole list. elenco.luau says what
-- there is; this only shows it. The same file in both worlds of the bride and
-- the groom.
export type Task = { title: string, hint: string, have: number?, of: number?, done: boolean?, side: boolean? }
-- The key in that slot, as the player moved it (lang::tr).
local KEYS: { [string]: string } = { cimitero = "{key:cimitero:missioni}: tutte le missioni", wasteland = "{key:wasteland:missioni}: tutte le missioni",
                                 laboratorio = "{key:laboratorio:missioni}: tutte le missioni" }
local M = {}
M.hidden = false                 -- on a player's machine: something else is there

local heard: { Task } = {}
function M.shows(world: string)
    core.register_key(world .. ":missioni", "J", "Tutte le missioni")
    core.event.on("core:net_message", function(ev)
        local w = string.split(ev.text :: string, "\t")
        if w[1] ~= "missioni" then return end
        heard = {}
        for i = 2, #w - 3, 4 do table.insert(heard, { title = w[i], hint = w[i + 1], have = tonumber(w[i + 2]), of = tonumber(w[i + 3]) }) end
    end)
    core.event.on("core:input", function(ev)
        if ev.action == `key_{world}:missioni` then core.net.send(0, "missioni") end
    end)
    core.hud.pass(world .. ":missioni", 80, function()
        if #heard == 0 or M.hidden or not core.engine_hud_on() then return end
        core.hud.zoom(0, 0.2, core.hud.scale())
        local x, y = 0.006, 0.2
        local function say(text: string, size: number, r: number, g: number, b: number)
            core.hud.text(x + 0.0012, y + 0.0018, text, size, 0, 0, 0, 0, 170)
            core.hud.text(x, y, text, size, 0, r, g, b, 240)
            y += size + 0.007
        end
        say("Missioni", 0.019, 200, 190, 150)
        for i, t in heard do
            local first = i == 1
            if i == 2 then
                y += 0.008
                say("In più", 0.017, 170, 165, 150)
            end
            say(t.title, if first then 0.024 else 0.020, 245, 235, if first then 190 else 215)
            if t.of then
                core.hud.text(x, y, `{t.have} / {t.of}`, 0.018, 0, 255, 214, 120, 240)
                y += 0.024
            end
            say(t.hint, if first then 0.0185 else 0.017, 222, 222, 226)
        end
        y += 0.004
        core.hud.text(x, y, KEYS[world], 0.018, 0, 170, 170, 160, 235)
    end)
end

-- `list`: for that player, what the bar shows, the story's first; and all of it, for the page.
function M.start(world: string, name: string, list: (number) -> { Task }, all: (number) -> { Task })
    local page = world .. "_missioni"
    core.page_register(page, name)
    local function show(p: number)
        local out = { "# " .. name, "" }
        -- Done, or what is to be done now; what comes after it is not told yet.
        local now, after = true, false
        for _, t in all(p) do
            if t.side and not after then
                after = true
                table.insert(out, "")
                table.insert(out, "# In più")
            end
            local how = if t.of and not t.done then ` ({t.have} / {t.of})` else ""
            if t.done then table.insert(out, `| {t.title} | fatta |`)
            elseif t.side or now then
                table.insert(out, `| {t.title}{how} | da fare |`)
                table.insert(out, "> " .. t.hint)
                if not t.side then now = false end
            end
        end
        core.page_show(p, page, table.concat(out, "\n"))
    end
    core.event.on("core:page_open", function(ev) if ev.page == page then show(ev.player :: number) end end)
    core.event.on("core:net_message", function(ev) if ev.text == "missioni" then show(ev.player :: number) end end)
    local said: { [number]: { text: string, at: number } } = {}
    local clock, again = 0.0, 0.0
    core.event.on("core:tick", function(ev)
        clock += ev.dt
        again -= ev.dt
        if again > 0 then return end
        again = 0.7
        local here: { [number]: boolean } = {}
        for _, p in core.players() do
            here[p] = true
            local parts = { "missioni" }
            for _, t in list(p) do
                for _, w in { t.title, t.hint, if t.have then tostring(t.have) else "", if t.of then tostring(t.of) else "" } do table.insert(parts, w) end
            end
            local text = table.concat(parts, "\t")
            local s = said[p]
            -- Again now and then: somebody just come in may not have heard the first.
            if s == nil or s.text ~= text or clock - s.at > 6 then
                said[p] = { text = text, at = clock }
                core.net.send(p, text)
            end
        end
        for p in said do if not here[p] then said[p] = nil end end
    end)
end
return M
