--!strict
-- Dado, who helped the engineer build all this and has waited since: small,
-- square, exact. First he is a head on the bench in the workshop; with his
-- seven pieces found (stanze.luau) he is put together by hand, which is how a
-- player learns to do it again when l'Ospite takes him apart (ospite.luau).
--
-- Down, he is in two places: his body where he fell, his head rolled some way
-- off, talking. Whoever walks into the head has it in their arms; next to the
-- body the right button, held three seconds, puts him together. A blow throws
-- the hand off, it does not undo what it has done; two hands go twice as fast. As often as it
-- takes: he has a patch more each time.
local A = require("./arnesi")
local L = require("./layout")
local S = require("./stato")
local T = require("./talk")
local F = require("./faces")
local D = {}

core.register_mob("laboratorio:dado", core.register_model("laboratorio:dado", "dado.gltf"), 1000, 5.2, "worker", 0, 1, 1, "", 1, nil, true, nil, false, "mod:never")
core.register_mob("laboratorio:dado_testa", core.register_model("laboratorio:dado_testa", "dado_testa.gltf"), 1000, 0, "worker", 0, 1, 1, "", 1, nil, false, nil, false, "mod:never")
core.register_model("laboratorio:dado_corpo", "dado_corpo.gltf")
-- The same with his welding arm on (arma.luau).
core.register_mob("laboratorio:dado_armato", core.register_model("laboratorio:dado_armato", "dado_armato.gltf"), 1000, 5.2, "worker", 0, 1, 1, "", 1, nil, true, nil, false, "mod:never")
core.register_model("laboratorio:dado_corpo_armato", "dado_corpo_armato.gltf")

local TIME = 3.0                         -- seconds of one hand
local WHOLE = 5                          -- blows he takes
local BETWEEN = 1.5                      -- seconds from one to the next: a ray that lies on him is one blow
local FRESH = 12.0                       -- just mended, nothing touches him for so long: time for what he was mended for
local safe = 0.0
D.does = "banco"                         -- banco, va, giu; "via" where there is none of him
D.id = 0
D.pieces = 0                             -- of the seven, on the bench
D.hp = WHOLE
D.patches = 0
D.armed = false                          -- his arm is on him: he shoots
D.fit = false                            -- and it is there to be put on, by whoever holds the button
D.fitted = function() end :: () -> ()
local aims = 0.0                         -- until then he stands and points
-- What a fight has him do: where to stand, and how. Asked every half second.
D.job = nil :: ((number) -> (number?, number, number, string))?
local face = F.new(0)
local head = { x = 0.0, y = 0.0, z = 0.0, by = 0, vx = 0.0, vz = 0.0 }
local body = { x = 0.0, y = 0.0, z = 0.0, yaw = 0.0 }
local done = 0.0                         -- how far the hands have got, 0..1
local think, clip, spoke, whine = 0.0, "", -99.0, 0.0
local near: { [number]: string } = {}

function D.actor(): T.Actor
    return { id = D.id, name = "Dado", colour = "127,233,255", voice = "laboratorio:dado_parla", beat = 5, up = 1.0, face = face }
end
-- A word in passing, on everybody's screen: no scene, the fight goes on.
function D.says(text: string, force: boolean?)
    if D.does == "via" or not force and A.clock - spoke < 4 then return end
    spoke = A.clock
    A.tell(0, "dado", text)
    local x, y, z = D.place()
    A.sound("dado_parla", x, y + 1, z)
end
-- The same for one player only (guida.luau), and how long since they last heard him.
local heard: { [number]: number } = {}
function D.tells(p: number, text: string)
    heard[p] = A.clock
    A.tell(p, "dado", text)
    local x, y, z = D.place()
    A.sound("dado_parla", x, y + 1, z)
end
function D.quiet(p: number): number return A.clock - math.max(spoke, heard[p] or -99) end
function D.parts() return head, body end
-- Where he is: whole, his feet; down, his head, which is what talks.
function D.place(): (number, number, number)
    if D.id ~= 0 then
        local x, y, z = core.mob_pos(D.id)
        if x then return x, y, z end
    end
    return head.x, head.y, head.z
end
function D.up(): boolean return D.does == "va" end
function D.act(name: string)
    if D.id ~= 0 and clip ~= name then
        clip = name
        core.mob_act(D.id, name, "")
    end
end

local function gone()
    if D.id ~= 0 then core.mob_remove(D.id) end
    D.id, clip = 0, ""
end
local function said()
    if D.does == "giu" then
        A.tell(0, "giu", body.x, body.y, body.z, body.yaw, head.x, head.y, head.z, head.by, done, if D.armed then 1 else 0)
    else A.tell(0, "su") end
end
function D.stands(x: number, y: number, z: number)
    gone()
    D.does, D.hp, done, head.by = "va", WHOLE, 0, 0
    D.id = core.spawn_mob(if D.armed then "laboratorio:dado_armato" else "laboratorio:dado", x, y, z)
    core.mob_undying(D.id, true)
    face = F.new(D.id)
    said()
end
function D.arms(on: boolean)
    if D.armed == on then return end
    D.armed = on
    if D.up() and D.id ~= 0 then
        core.mob_become(D.id, if on then "laboratorio:dado_armato" else "laboratorio:dado")
        core.mob_undying(D.id, true)
        clip = ""
    end
end
-- One shot that way: turned to it, the arm up, a moment.
function D.points(x: number, z: number)
    aims = A.clock + 0.45
    clip = ""
    core.mob_face(D.id, x, z)
    D.act("spara")
end
-- Both hands on the machine's arm: he cannot.
function D.holds(): boolean return clip == "regge" end
function D.on_bench()
    gone()
    D.does, done = "banco", 0
    D.id = core.spawn_mob("laboratorio:dado_testa", L.DADO.x, L.DADO.y, L.DADO.z)
    core.mob_undying(D.id, true)
    head.x, head.y, head.z = L.DADO.x, L.DADO.y, L.DADO.z
    face = F.new(D.id)
    said()
end
function D.leaves()
    gone()
    D.does = "via"
    said()
end
function D.moves(x: number, y: number, z: number) if D.up() then core.mob_place(D.id, x, y, z) end end

local HIT = { "Ahi. Uno su cinque.", "Annotato.", "Questo pannello era originale.", "Sono fragile. C'è scritto anche sul fianco." }
local FALLS = { "Sono caduto. Tutto intero no.", "La testa è qui! Il resto è là.", "Pezzi: sette. Collegati: zero.", "Non correte. Anzi, correte." }
local BACK = { "Tre secondi netti. Come al banco.", "Il braccio sinistro è storto. Lo tengo.", "Un'altra toppa. Mi dona.", "Riprendo da dove ero caduto." }
-- One more blow. True if it took him apart.
function D.hit(fx: number, fz: number): boolean
    if not D.up() or A.clock < safe then return false end
    safe = A.clock + BETWEEN
    D.hp -= 1
    local x, y, z = D.place()
    A.sound("dado_colpo", x, y + 0.8, z)
    A.tell(0, "scintille", x, y + 0.8, z)
    if D.hp > 0 then
        D.says(HIT[math.random(#HIT)])
        return false
    end
    body.x, body.y, body.z, body.yaw = x, y, z, math.random() * 6
    head.x, head.y, head.z, head.by = x, y, z, 0
    local l = math.max(math.sqrt(fx * fx + fz * fz), 0.01)
    head.vx, head.vz = fx / l * 7, fz / l * 7
    gone()
    D.does, done = "giu", 0
    A.sound("dado_ferma", x, y + 0.8, z)
    D.says(FALLS[math.random(#FALLS)], true)
    said()
    return true
end

-- Whether somebody's right button is a hand on him now.
local function by_hand(p: number): boolean
    if D.does == "banco" then
        if D.pieces < 7 then return false end
    elseif D.does == "va" and D.fit then
        local hx, hy, hz = D.place()
        local x, y, z = core.player_pos(p)
        return x ~= nil and (x - hx) ^ 2 + (z - hz) ^ 2 < 3 ^ 2 and math.abs(y - hy) < 2
    elseif D.does ~= "giu" or head.by == 0 then return false end
    local bx, by, bz = body.x, body.y, body.z
    if D.does == "banco" then bx, by, bz = L.DADO.x, L.DADO.y - 1, L.DADO.z end
    local x, y, z = core.player_pos(p)
    return x ~= nil and (x - bx) ^ 2 + (z - bz) ^ 2 < 3.2 ^ 2 and math.abs(y - by) < 2.5
end
D.mended = function(_: boolean) end :: (first: boolean) -> ()
local function mends(dt: number)
    local hands = 0
    for p, s in A.players do
        local word = if not by_hand(p) then "0" elseif D.does == "va" then "2" else "1"
        if near[p] ~= word then
            near[p] = word
            A.tell(p, "ripara", word)
        end
        if word ~= "0" and s.holding > 0 then hands += 1 end
    end
    if D.does == "va" and not D.fit then done = 0 end
    if hands == 0 then return end
    local was = done
    done = math.min(1, done + dt * hands / TIME)
    if was // 0.17 ~= done // 0.17 then
        local x, y, z = body.x, body.y, body.z
        if D.does == "banco" then x, y, z = L.DADO.x, L.DADO.y, L.DADO.z elseif D.does == "va" then x, y, z = D.place() end
        A.sound("ripara", x, y + 0.5, z)
        A.tell(0, "scintille", x, y + 0.6, z)
    end
    A.tell(0, "barra", done)
    if done < 1 then return end
    A.tell(0, "barra", -1)
    if D.does == "va" then
        done, D.fit = 0, false
        for _, s in A.players do s.holding = 0 end
        local x, y, z = D.place()
        A.sound("dado_torna", x, y + 1, z)
        D.fitted()
        return
    end
    local first = D.does == "banco"
    if first then D.stands(L.DADO.x + 2.6, L.G + 1, L.DADO.z - 1.6)
    else
        D.patches += 1
        S.set("toppe", tostring((tonumber(S.get("toppe")) or 0) + 1))
        D.stands(body.x, body.y, body.z)
        safe = A.clock + FRESH
        D.says(BACK[math.random(#BACK)], true)
    end
    for _, s in A.players do s.holding = 0 end
    A.sound("dado_torna", body.x, body.y + 1, body.z)
    D.mended(first)
end

local function rolls(dt: number)
    if head.by ~= 0 then
        local x, y, z = core.player_pos(head.by)
        if x == nil or A.players[head.by] == nil or core.health(head.by) <= 0 then head.by = 0
        else head.x, head.y, head.z = x, y, z end
        return
    end
    local v = math.sqrt(head.vx ^ 2 + head.vz ^ 2)
    if v > 0.2 then
        local _, _, _, wall = core.raycast(head.x, head.y + 0.4, head.z, head.vx / v, 0, head.vz / v, 0.5 + v * dt)
        if wall then head.vx, head.vz = -head.vx * 0.5, -head.vz * 0.5
        else head.x, head.z = head.x + head.vx * dt, head.z + head.vz * dt end
        head.vx, head.vz = head.vx * (1 - 1.6 * dt), head.vz * (1 - 1.6 * dt)
    end
    local _, _, _, down = core.raycast(head.x, head.y + 0.5, head.z, 0, -1, 0, 40)
    if down == nil or down > 6 then head.x, head.y, head.z, head.vx, head.vz = body.x, body.y, body.z, 0, 0   -- not into the pit
    else head.y = math.max(head.y + 0.5 - down, head.y - 9 * dt) end
    for p in A.players do
        local x, y, z = core.player_pos(p)
        if x and (x - head.x) ^ 2 + (z - head.z) ^ 2 < 1.5 ^ 2 and math.abs(y - head.y) < 1.8 then
            head.by = p
            A.sound("preso", x, y + 1, z)
            A.tell(p, "avviso", "Hai la testa di Dado. Portala al corpo, poi tieni premuto il destro.")
            D.says("Piano. Vedo tutto storto.", true)
            break
        end
    end
end

local function goes()
    if T.about(D.id) then
        core.mob_goto(D.id, D.place())
        return
    end
    if A.clock < aims then return end
    if clip == "spara" then D.act("") end         -- the arm down again, whatever he does next
    local x, y, z = D.place()
    -- Still, while somebody is at his arm.
    if D.fit then
        local q, near_by = A.nearest(x, y, z)
        local qx, _, qz = core.player_pos(q)
        if near_by < 3.5 and qx then
            if core.mob_going(D.id) then core.mob_goto(D.id, math.floor(x), math.floor(y), math.floor(z)) end
            D.act("")
            core.mob_face(D.id, qx, qz)
            return
        end
    end
    if D.job then
        local gx, gy, gz, how = (D.job :: any)(D.id)
        if gx then
            if (gx - x) ^ 2 + (gz - z) ^ 2 > 2 then
                D.act("")
                if math.abs(gy - y) > 3 or (gx - x) ^ 2 + (gz - z) ^ 2 > 30 ^ 2 then core.mob_place(D.id, gx, gy, gz) else core.mob_goto(D.id, math.floor(gx), math.floor(gy), math.floor(gz)) end
            else D.act(how) end
            return
        end
    end
    local p, far = A.nearest(x, y, z)
    if p == 0 then return end
    local px, py, pz = core.player_pos(p)
    if px == nil then return end
    if far > 26 or math.abs(py - y) > 5 and core.node_solid(core.get_block(math.floor(px), math.floor(py - 0.5), math.floor(pz))) then
        core.mob_place(D.id, px, py, pz)
    elseif far > 4 then
        D.act("")
        core.mob_goto(D.id, math.floor(px + (x - px) / far * 2.4), math.floor(py), math.floor(pz + (z - pz) / far * 2.4))
    elseif not core.mob_going(D.id) then
        D.act("")
        core.mob_face(D.id, px, pz)
    end
end

local tell_again = 0.0
function D.step(dt: number)
    if D.does == "via" then return end
    mends(dt)
    if D.does == "giu" then
        rolls(dt)
        whine -= dt
        if whine <= 0 then
            whine = 14
            D.says(if head.by == 0 then "Qui. A sinistra. La tua altra sinistra." else "Il corpo è quello che non parla.")
        end
        said()
        return
    end
    tell_again -= dt
    if tell_again <= 0 then
        tell_again = 2
        said()
    end
    if D.up() then
        if core.mob_pos(D.id) == nil then return D.stands(L.DADO.x, L.G + 1, L.DADO.z - 1.6) end
        local x, y, z = D.place()
        if y < L.G - 4 and D.job ~= nil then
            local p = A.nearest(x, y, z)
            local px, py, pz = core.player_pos(p)
            if px and py > L.G - 4 then core.mob_place(D.id, px, py, pz) end
        end
        think -= dt
        if think <= 0 then
            think = 0.4
            goes()
        end
    end
end
return D
