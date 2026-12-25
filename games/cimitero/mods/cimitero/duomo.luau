--!strict
-- The way to the Celebrante. Once the minute of the wedding has passed
-- (borgo.luau) he is no longer in the cemetery's own cathedral: he has taken
-- himself another, larger than any there ever was, and torn it off with him.
-- One goes there by an arch in the old one's side aisle (archi.luau), and over the void: candles as
-- big as rocks, under a rain of wax; a bridge that the great censers cross;
-- panes of a window that hold for a moment. Between them three rocks, each
-- with those who guard it and with a seal of his: ears, eyes, mouth. Broken
-- the first, there is the bridge; the second, the panes; the third, the doors.
--
-- What it looks like is in layout.luau (L.DUOMO); gloria.luau is what moves
-- there, on a player's machine.
local L = require("./layout")
local A = require("./conta")
local K = require("./compagnia")
local C = require("./cose")
local T = require("./talk")
local Z = require("./zone")
local P = require("./punti")
local M = {}
local D = L.DUOMO
local AX = L.AX
local B: { [string]: number }
local now = 0.0

A.meets("duomo_1", { { 0, "cerimoniere" }, { 0, "prefiche" } })
A.meets("duomo_2", { { 0, "vetrata", "ombra" }, { 0, "portatori" } })
A.meets("duomo_3", { { 0, "orologiaio", "cerimoniere" }, { 0, "vetrata", "ombra", "ombra" } })
local SAID = {
    "Il primo sigillo si crepa. Nel vuoto si stende un ponte, e qualcuno ricomincia a far oscillare i turiboli.",
    "Il secondo sigillo si crepa. Davanti a te si accendono lastre di vetro: reggono un momento, non di più.",
    "Il terzo sigillo si crepa. Le porte della cattedrale si aprono.",
}
local HERS = {
    { "Lisandra", "Le orecchie. Adesso qualcuno le sente, quelle parole." },
    { "Lisandra", "Gli occhi. Guardalo bene, quando ci arrivi: sotto la cera non c'è nessuno." },
    { "Lisandra", "La bocca. Entra. Ti raggiungo dentro." },
}

local function sealed(i: number): boolean return core.storage_get("duomo:sigillo" .. i) ~= "1" end
local function come(): number                                    -- how far: 1 to 4
    for i = 1, 3 do if sealed(i) then return i end end
    return 4
end
local function open(): boolean
    local act = core.storage_get("atto2")
    return act == "1" or act == "fine"
end
local function notes(p: number, ...: any) core.net.send(p, "nozze\t" .. table.concat({ ... }, "\t")) end

-- ------------------------------------------------------------ going there, and back
type Going = { t: number, x: number, y: number, z: number, way: number, there: boolean, title: { string }? }
local going: { [number]: Going } = {}
local left: { [number]: number } = {}
local safe: { [number]: { number } } = {}
local function sends(p: number, x: number, y: number, z: number, way: number, title: { string }?)
    if going[p] then return end
    going[p] = { t = 0, x = x, y = y, z = z, way = way, there = false, title = title }
    safe[p] = nil
    notes(p, "buio", 1)
    K.duello.spares(p, 4)
    local ax, ay, az = core.player_pos(p)
    if ax and ay and az then core.play_sound("cimitero:borgo_strappo", ax, ay + 1, az) end
end
function M.enters(p: number)
    local n = come()
    sends(p, AX + 0.5, D.y, D.enter[n], 1, nil)
end
function M.comes_back(p: number) sends(p, D.arch.x + 5, L.G + 1, D.arch.z, -1) end
-- Which of the arches on the way is open: archi.luau.
function M.reached(): number return if open() then come() else 0 end
local function travels(p: number, g: Going, dt: number)
    local was = g.t
    g.t += dt
    if g.t < 0.7 then return end
    if g.there then
        if g.t > 2.6 then                             -- the rest of it has the time to arrive in the dark
            going[p] = nil
            left[p] = now
            notes(p, "buio", 0)
            if g.title then notes(p, "titolo", g.title[1], g.title[2]) end
        end
        return
    end
    if was < 0.7 or was // 0.4 ~= g.t // 0.4 then core.player_place(p, g.x, g.y + 0.05, g.z, if g.way == 1 then 0 else 1, 0, if g.way == 1 then 1 else 0) end
    local under = core.get_block(g.x // 1, g.y - 1, g.z // 1)
    if g.t > 1.1 and under and core.node_solid(under) then
        core.player_place(p, g.x, g.y + 0.05, g.z, if g.way == 1 then 0 else 1, 0, if g.way == 1 then 1 else 0)
        g.there, g.t = true, 0.7
        core.net.send(p, if g.way == 1 then "gira\t180" else "gira\t90")
    elseif g.t > 12 then g.there, g.t = true, 0.7 end
end

-- ------------------------------------------------------------ the three rocks, and who is on them
local function rock(x: number, z: number): number?
    for i = 2, 4 do
        local o = D.isles[i]
        if (math.abs(x - AX - o.u) / o.rx) ^ o.p + (math.abs(z - o.z) / o.rz) ^ o.p < 0.86 then return i - 1 end
    end
    return nil
end
local quiet: { [number]: number } = {}
local function calls(p: number, x: number, y: number, z: number, dt: number)
    local n = rock(x, z)
    if n == nil or not sealed(n) or T.of(p) or going[p] or math.abs(y - D.y) > 3 or K.F.count(p, 34) > 0 then
        quiet[p] = 1.2
        return
    end
    quiet[p] = (quiet[p] or 1.2) - dt
    if quiet[p] > 0 then return end
    local m = A.next("duomo_" .. n, 0)
    if m == nil then
        P.opens("sigillo" .. n)
        return
    end
    local o = D.isles[n + 1]
    local k = 0
    quiet[p] = 3
    A.brings(m, function(what)
        k += 1
        for try = 0, 15 do
            local a = math.atan2(o.z - z, AX + o.u - x) + (k // 2) * (if k % 2 == 0 then 0.9 else -0.9) + (try // 2) * (if try % 2 == 0 then 0.4 else -0.4)
            for _, r in { 7.5, 5.5 } do
                local ax, az = x + math.cos(a) * r, z + math.sin(a) * r
                if rock(ax, az) ~= n then continue end
                local h = K.floor(ax, D.y, az)
                if h == nil or math.abs(h - D.y) > 0.6 then continue end
                if (require("./" .. what) :: any).add(ax, h, az) then return true end
            end
        end
        return false
    end)
end
local function breaks(n: number, p: number)
    core.storage_set("duomo:sigillo" .. n, "1")
    core.net.send(0, "nozze\tscossa\t6")
    for _, q in core.players() do
        core.notice(q, SAID[n])
        notes(q, "dice", HERS[n][1], HERS[n][2])
    end
    if p ~= 0 then K.stile.pay(p, 10) end
    local s = D.seals[n]
    C.burst("scoppio", s.x, D.y + 1.2, s.z)
    if n == 3 then core.play_sound("cimitero:duomo_porta", AX + 0.5, D.y + 5, D.z0) else core.play_sound("cimitero:celebrante_spezza", s.x, D.y + 2, s.z) end
end
local function seals()
    for n = 1, 3 do
        local key = "sigillo" .. n
        if sealed(n) and not P.has(key) then
            P.adds(key, "sigillo", D.seals[n].x, D.y, D.seals[n].z, 34, 0.75, function(p) breaks(n, p) end, nil, not A.over("duomo_" .. n))
        end
    end
end

-- ------------------------------------------------------------ what is there only once it is won
local laid, looks = 0, 0.0
local gate = ""
local panes: { { t: number, there: number } } = {}
for _ in L.LASTRE do table.insert(panes, { t = -1, there = -1 }) end
local function pane(i: number, id: number)
    if panes[i].there == id then return end
    panes[i].there = id
    local c = L.LASTRE[i]
    for u = -1, 1 do for z = -1, 1 do core.set_block(c[1] + u, D.y - 1, c[2] + z, id) end end
end
local function there(dt: number)
    looks -= dt
    if looks <= 0 then
        looks = 0.05
        -- The bridge, a row at a time; and over and over, for a place made anew has none.
        if not sealed(1) then
            for _ = 1, 5 do
                laid = laid % #L.PASSI[1] + 1
                local c = L.PASSI[1][laid]
                if core.get_block(c[1], c[2], c[3]) == 0 then
                    core.set_block(c[1], c[2], c[3], if math.abs(c[1] - AX) == 2 then B.marmo elseif c[3] % 7 == 0 then B.marmo_scuro else B.lastra)
                    if laid % 10 == 3 then
                        core.play_sound("cimitero:borgo_ponte", c[1], c[2] + 1, c[3])
                        C.burst("polvere", c[1] + 0.5, c[2], c[3] + 0.5)
                    end
                end
            end
        end
    end
    local want = if sealed(3) or L.messa then "chiusa" else "aperta"
    if gate ~= want then
        local c = L.PASSI[3][1]
        if core.get_block(c[1], c[2], c[3]) ~= nil then
            gate = want
            for _, e in L.PASSI[3] do core.set_block(e[1], e[2], e[3], if want == "chiusa" then (if e[3] == D.z0 then B.catene else 0) else 0) end
        end
    end
end
-- Each pane: whole, red a moment after somebody is on it, gone; and back.
local HOLDS, GONE = 0.95, 2.6
local function glass(dt: number)
    local on: { [number]: boolean } = {}
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x and y and z and z > 1536 and z < 1564 and y > D.y - 0.6 and y < D.y + 0.3 then
            for i, c in L.LASTRE do if math.abs(x - c[1] - 0.5) < 1.7 and math.abs(z - c[2] - 0.5) < 1.7 then on[i] = true end end
        end
    end
    for i, s in panes do
        if sealed(2) then
            pane(i, 0)
            continue
        end
        if s.t < 0 then
            pane(i, if i % 2 == 0 then B.vetro_blu else B.vetro_viola)
            if on[i] then
                s.t = 0
                pane(i, B.vetro_rosso)
                core.play_sound("cimitero:duomo_lastra", L.LASTRE[i][1], D.y, L.LASTRE[i][2])
            end
        else
            local was = s.t
            s.t += dt
            if was < HOLDS and s.t >= HOLDS then
                pane(i, 0)
                C.burst("vetri", L.LASTRE[i][1] + 0.5, D.y - 0.5, L.LASTRE[i][2] + 0.5)
            elseif s.t > HOLDS + GONE then s.t = -1 end
        end
    end
end

-- ------------------------------------------------------------ the rain, and the censers
local rain = 0.0
local swing, told = 0.0, 0.0
local PERIOD = 3.6                             -- there and back
local function dangers(dt: number)
    local on_candles, on_bridge = {}, {}
    for _, p in core.players() do
        local x, y, z = core.player_pos(p)
        if x == nil or y == nil or z == nil or core.health(p) <= 0 then continue end
        if z > 1423 and z < 1459 then table.insert(on_candles, p) end
        if z > 1470 and z < 1530 then table.insert(on_bridge, p) end
    end
    rain -= dt
    if rain <= 0 and #on_candles > 0 then
        rain = 2.1
        for _, p in on_candles do
            local x, _, z = core.player_pos(p)
            if x and z then Z.adds("tonda", x, D.y, z, 1.7, 0, 1.2, 3, "cera", 0, 1, "via") end
        end
        local c = D.steps[math.random(#D.steps)]
        Z.adds("tonda", AX + c[1] + 0.5, D.y, c[2] + 0.5, 1.9, 0, 1.5, 3, "cera", 0, 1, "via")
    end
    if #on_bridge > 0 and not sealed(1) then
        local was = swing
        swing += dt
        told -= dt
        if told <= 0 then
            told = 1.5
            core.net.send(0, string.format("gloria\tturiboli\t%.3f\t%.2f", swing % PERIOD, PERIOD))
        end
        for i, z in D.swings do
            -- Over the bridge twice in a period; red under it as long before as one needs to stop.
            local k, k0 = (swing + 0.95) / (PERIOD / 2) + i * 0.5, (was + 0.95) / (PERIOD / 2) + i * 0.5
            if k // 1 ~= k0 // 1 then
                Z.adds("striscia", AX - 2.1, D.y, z, 5.2, 2.6, 0.95, 5, "schianto", 1, 0, "via")
                if i % 2 == (k // 1) % 2 then core.play_sound("cimitero:celebrante_turibolo", AX, D.y + 3, z) end
            end
        end
    end
    Z.step(dt, if #on_bridge > 0 then on_bridge else on_candles, function(g)
        if g.style == "cera" then core.play_sound("cimitero:celebrante_cera", g.x, g.y, g.z) end
    end, "via")
end

-- ------------------------------------------------------------
local shown: { [number]: number } = {}
local over: { [number]: boolean } = {}         -- who was there a moment ago
local function step(p: number, dt: number)
    local g = going[p]
    if g then return travels(p, g, dt) end
    local x, y, z = core.player_pos(p)
    if x == nil or y == nil or z == nil or core.health(p) <= 0 then return end
    shown[p] = (shown[p] or 0) - dt
    if shown[p] <= 0 and z > 120 then
        shown[p] = 2.5
        core.net.send(p, `gloria\tarco\t{M.reached()}`)
    end
    local was = over[p]
    over[p] = L.in_duomo(z)
    if over[p] and was == false and come() == 1 then notes(p, "titolo", "La cattedrale in fuga", "Quando non è bastata una chiesa, se n'è portato via un'altra") end
    if not L.in_duomo(z) then
        return
    end
    if L.upside(z) then return end                                  -- his: celebrante.luau
    if y < D.low then
        local s = safe[p] or { AX + 0.5, D.y, D.enter[come()] }
        core.player_place(p, s[1], s[2] + 0.05, s[3], 0, 0, 1)
        if core.health(p) > 2 then core.damage(p, 1) end
        K.duello.spares(p, 1.5)
        core.net.send(p, "borgo\tcade")
        core.play_sound("cimitero:borgo_foglio", s[1], s[2], s[3])
        return
    end
    if K.duello.ground(p) and (z < 1538 or z > 1563) then
        local under = core.get_block(x // 1, (y - 0.3) // 1, z // 1)
        if under and core.node_solid(under) and y > D.y - 1.5 and y < D.y + 1.5 then safe[p] = { x // 1 + 0.5, y, z // 1 + 0.5 } end
    end
    if not L.messa then calls(p, x, y, z, dt) end
end

function M.start(nodes: { [string]: number })
    B = nodes
    core.event.on("core:used", function(ev)
        if ev.id ~= B.stele then return end
        for _, s in D.steli do
            if s.x == ev.x and s.z == ev.z then
                ev.cancel = true
                core.notice(ev.player :: number, s.says)
            end
        end
    end)
    -- From elsewhere, and for trying it: from that rock on (1 to 3; 4, the doors open); 0, all of it forgotten.
    core.event.define("cimitero:duomo", { fields = { part = "number" } })
    core.event.on("cimitero:duomo", function(ev)
        local n = ev.part :: number
        P.clear("sigillo")
        for i = 1, 3 do
            core.storage_set("duomo:sigillo" .. i, if i < n then "1" else "")
            A.again_there("duomo_" .. i, i < n)
        end
        if n < 2 then
            for _, c in L.PASSI[1] do if (core.get_block(c[1], c[2], c[3]) or 0) ~= 0 then core.set_block(c[1], c[2], c[3], 0) end end
        end
        gate = ""
        if n > 0 then
            core.event.emit("cimitero:lisandra", { souls = -2 })
            core.storage_set("fede", "1")
            core.storage_set("borgo:orologio", "1")
            core.storage_set("atto2", "1")
        end
    end)
    core.event.define("cimitero:va_al_duomo", { fields = { player = "number" } })
    core.event.on("cimitero:va_al_duomo", function(ev) M.enters(ev.player :: number) end)
    core.event.on("core:tick", function(ev)
        local dt = ev.dt :: number
        now += dt
        local any = false
        for _, p in core.players() do
            step(p, dt)
            local _, _, z = core.player_pos(p)
            if z and L.in_duomo(z) then any = true end
        end
        if not any then return end
        seals()
        there(dt)
        glass(dt)
        dangers(dt)
        for _, t in K.all do
            for id in t.bodies do
                local x, y, z = core.mob_pos(id)
                if x and y and z and L.in_duomo(z) and y < D.y - 7 and not L.messa then
                    C.burst("anima", x, y + 2, z)
                    core.mob_hurt(id, 999, x, z)
                    for _, p in core.players() do K.stile.gain(p, 25) end
                end
            end
        end
    end)
end
return M
