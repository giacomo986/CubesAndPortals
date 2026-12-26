--!strict
-- Il Tamburino: a drummer on the roof of a car the others push. While the drums
-- go, the Moltiplicati strike all together, on the beat and only on the beat;
-- between one and the next they go round. Silenced, they do not know what to do.
--
-- Before a change of rhythm the sticks go up and click twice. Struck, a solo:
-- it knocks away whoever is under it. Half beaten, the head ends up inside a
-- drum for a while. Tied up alive the feet go on, and point at the cans.
local A = require("./conta")
local W = require("./banda")
local C = require("./cose")
local HP, ROOF = 34, 1.3
W.kind("tamburino", 3)
W.kind("tamburino_rotto", 3)
W.model("carro")
W.model("tamburi")

local T = {}
type Drum = { b: W.Body, x: number, y: number, z: number, a: number, key: string, does: string, t: number, rhythm: number, beat: number, n: number, solo: number, stuck: boolean, says: string, until_: number }
local all: { Drum } = {}
local made = 0
-- One bar of each: how long a beat is, what is struck on each of eight, and on which the raiders go.
local BARS = {
    { beat = 0.34, hits = { "grave", "", "medio", "", "grave", "medio", "medio", "" }, goes = 8, every = 2 },
    { beat = 0.26, hits = { "grave", "medio", "", "medio", "grave", "", "medio", "piatto" }, goes = 8, every = 2 },
    { beat = 0.19, hits = { "grave", "medio", "medio", "grave", "medio", "medio", "grave", "piatto" }, goes = 8, every = 2 },
}
function T.add(x: number, y: number, z: number): boolean
    local h = W.floor(x, y, z)
    if h == nil then return false end
    local b = W.spawn("tamburino", x, h + ROOF, z, HP)
    if b == nil then return false end
    made += 1
    W.act(b, "ritmo_1")
    table.insert(all, { b = b, x = x, y = h, z = z, a = 0, key = "tamburo" .. made, does = "plays", t = 0, rhythm = 1, beat = 0, n = 0, solo = 4, stuck = false, says = "round", until_ = 0 })
    return true
end
local function now(g: Drum, what: string, clip: string)
    g.does, g.t = what, 0
    W.act(g.b, clip)
end

local function step(g: Drum, dt: number): boolean
    local b = g.b
    g.t += dt
    local x, y, z = core.mob_pos(b.id)
    if x == nil or W.bodies[b.id] == nil then
        C.clear(g.key)
        return false
    end
    local p, far = W.nearest(g.x, g.y, g.z)
    if p == 0 or far > 80 or g.does == "tied" and g.t > 25 then
        C.clear(g.key)
        W.gone(b)
        return false
    end
    local px, _, pz = core.player_pos(p)
    if px == nil then return true end
    local dx, dz = px - g.x, pz - g.z
    local flat = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
    local took = W.blows(b)
    g.solo -= dt
    if g.does ~= "tied" and took > 0 then
        b.hp -= if g.does == "stuck" then took * 1.5 else took
        if not b.broken and b.hp < HP / 2 then
            b.broken = true
            W.becomes(b, "tamburino_rotto")
            if g.does ~= "towed" then now(g, "stuck", "incastrato") end
            W.sound("tamburo_muto", x, y, z)
        elseif g.does == "plays" and g.solo <= 0 then
            now(g, "raises", "segnale")
            g.solo = 7
            W.glint(b)
            W.sound("tamburo_clic", x, y, z)
        end
    end
    if g.does == "towed" then
        -- Off his roof, on a harpoon's rope, and the car left there without him.
        g.says = "lost"
        if b.hp > 0 then return true end
        A.beaten(b.id)
        for _ = 1, 2 do W.beaten(p, x, y, z) end
        C.clear(g.key)
        C.burst("polvere", g.x, g.y, g.z)
        W.falls(b)
        return false
    end
    if b.hp <= HP / 6 and g.does ~= "tied" then
        now(g, "tied", "legato")
        core.play_sound("wasteland:resa", x, y + 1.5, z)
        A.beaten(b.id)
        for _ = 1, 2 do W.beaten(p, x, y, z) end
        core.notice(p, "Il Tamburino è legato. Con i piedi batte ancora, e indica i barattoli.")
    end
    local bar = BARS[g.rhythm]
    if g.does == "plays" then
        g.beat += dt
        if g.beat >= bar.beat then
            g.beat -= bar.beat
            g.n += 1
            local at = (g.n - 1) % 8 + 1
            if bar.hits[at] ~= "" then
                W.sound("tamburo_" .. bar.hits[at], x, y, z)
                C.burst("note", x, y + 0.7, z, if at == 1 then 1.2 else 0.3)
            end
            -- On the last beat of every second bar, all of them.
            if at == bar.goes and g.n // 8 % bar.every == 0 then
                g.says, g.until_ = "all", W.clock + 1.5
                C.burst("onda", g.x, g.y, g.z, 14, 8)
            end
        end
        if g.t > 9 then
            now(g, "changes", "segnale")
            W.sound("tamburo_clic", x, y, z)
        end
    elseif g.does == "changes" then
        if g.t > 0.4 and g.t - dt <= 0.4 then W.sound("tamburo_clic", x, y, z) end
        if g.t > 1 then
            g.rhythm = g.rhythm % 3 + 1
            g.n, g.beat = 0, 0
            if g.rhythm == 1 then now(g, "throws", "lancia") else now(g, "plays", "ritmo_" .. g.rhythm) end
        end
    elseif g.does == "throws" then
        if g.t > 1.1 then now(g, "plays", "ritmo_1") end
    elseif g.does == "raises" then
        if g.t > 0.55 then
            now(g, "solo", "assolo")
            C.burst("onda", g.x, g.y, g.z, 9, 5)
            for _, q in core.players() do
                local ax, ay, az = core.player_pos(q)
                if ax == nil then continue end
                local d = math.sqrt((ax - g.x) ^ 2 + (az - g.z) ^ 2)
                if d < 4 and math.abs(ay - g.y) < 3 then W.reaches(q, 2, (ax - g.x) / math.max(d, 0.1), (az - g.z) / math.max(d, 0.1), 9) end
            end
        end
    elseif g.does == "solo" then
        if g.t // 0.09 ~= (g.t - dt) // 0.09 then W.sound(if math.random() < 0.5 then "tamburo_medio" else "tamburo_grave", x, y, z) end
        if g.t > 1.3 then now(g, "plays", "ritmo_" .. g.rhythm) end
    elseif g.does == "stuck" then
        if g.t % 1.4 < dt then W.sound("tamburo_muto", x, y, z) end
        if g.t > 6.5 then now(g, "plays", "ritmo_" .. g.rhythm) end
    end
    if W.clock > g.until_ then g.says = "round" end
    if g.does == "stuck" then g.says = "lost" elseif g.does == "tied" then g.says = "" end
    -- The car: pushed along after them, as long as there is a drum to push it to.
    if g.does ~= "tied" and g.does ~= "stuck" and flat > 7 then
        g.a = W.turn(g.a, math.atan2(dz, dx), dt * 0.5)
        local ax, az = g.x + math.cos(g.a) * dt, g.z + math.sin(g.a) * dt
        if W.clear(ax + math.cos(g.a) * 1.8, g.y, az + math.sin(g.a) * 1.8) then
            g.x, g.z = ax, az
            g.y = W.settle(ax, g.y, az, dt)
        end
    end
    local yaw = math.atan2(-math.cos(g.a), -math.sin(g.a))
    C.thing(g.key .. "_c", "wasteland:carro", g.x, g.y, g.z, yaw, 0, 0)
    -- The drums in front of the drummer, both on the roof.
    local bounce = if g.does == "plays" then math.abs(math.sin(g.t / bar.beat * math.pi)) * 0.03 else 0
    C.thing(g.key .. "_t", "wasteland:tamburi", g.x + math.cos(g.a) * 0.15, g.y + ROOF + bounce, g.z + math.sin(g.a) * 0.15, yaw, 0, 0, 0.9)
    core.mob_place(b.id, g.x - math.cos(g.a) * 0.45, g.y + ROOF, g.z - math.sin(g.a) * 0.45)
    core.mob_face(b.id, g.x + math.cos(g.a) * 30, g.z + math.sin(g.a) * 30)
    return true
end
table.insert(W.steps, function(dt: number)
    for i = #all, 1, -1 do if not step(all[i], dt) then table.remove(all, i) end end
end)
table.insert(W.prey, function(offer)
    for _, g in all do
        if g.does == "tied" then continue end
        offer(g.b.id, 1, function()
            g.does, g.t = "towed", 0
            W.sound("tamburo_piatto", g.x, g.y, g.z)
            return W.caught(g.b, HP, "down", function() now(g, "stuck", "incastrato") end)
        end)
    end
end)
-- What a drum within hearing of there says to do.
function T.says(x: number, z: number): string
    for _, g in all do if (g.x - x) ^ 2 + (g.z - z) ^ 2 < 32 * 32 then return g.says end end
    return ""
end
return T
