--!strict
-- The plaza, when it is all over: whoever has seen every one of Pepe's bombs, and has beaten the last enemy and been to the
-- wedding, is looked for by the two of them. Pepe has number one hundred with him, with a piece of each of the others in it, and
-- will not light it: he says at last what he has believed since the first day. They light it together, and it glues
-- (cento_fx.luau): a small world, a piece of each in it, stays over the place for good.
-- From then on they turn up near there now and then, a bang at a time, and the number goes on.
local C = require("./conto")
local S = require("./scena")
local T = require("./talk")
local B = require("./bracciale")

core.register_item("miccia:cento", 1)
core.register_model("miccia:cento_held", "cento_held.gltf")

local WAIT = 40                     -- seconds in the sandbox before they come, for the end
local FIRST, LEAST, MOST = 900, 1500, 2700      -- seconds to the next bomb after the end; and from each to the one after
local GLUES = 250                   -- ticks it takes (cento_fx.luau)
local AFAR, HANGS = 15, 21          -- nodes: where the small world stays, behind them and over the ground
local FAR = { 12, 15, 9, 18 }       -- nodes from whoever they come for

local over = false                  -- the last enemy beaten, and the feast done with (mods/pact)
local chairs: { number }? = nil     -- where the wedding is: not there
local secs = 0
local since: { [number]: number } = {}          -- in the sandbox since
local due: { [number]: number } = {}            -- when the next bomb after the end is
local forced: { [number]: string } = {}         -- /miccia end, /miccia next
local begged: { [number]: number } = {}         -- /evento, and since when

core.event.on("core:world_ready", function()
    pcall(function() core.event.on("pact:count", function(ev) over = ev.state == "wed" end) end)
    pcall(function() core.event.on("wedding:stands", function(ev) chairs = { ev.x, ev.z } end) end)
end)
local function last(p: number): boolean         -- it is the end they have to come
    if forced[p] then return forced[p] == "end" end
    return not C.seen(p, "cento")
end
local function wants(p: number): boolean
    if forced[p] then return true end
    if C.seen(p, "cento") then return secs >= (due[p] or math.huge) end
    return over and C.ready(p) and secs - (since[p] or secs) >= WAIT
end

-- ------------------------------------------------ where: flat, clear, under the sky, and nobody's
local function floor_at(x: number, y: number, z: number): number?
    for _, d in { 0, 1, -1, 2, -2, 3, -3, 4, -4 } do
        if core.node_solid(core.get_block(x, y + d - 1, z)) and core.get_block(x, y + d, z) == 0 then return y + d end
    end
    return nil
end
local function flat(x: number, z: number, y: number): boolean
    local wrong = 0
    for dx = -3, 3 do
        for dz = -3, 3 do
            local floor = core.get_block(x + dx, y - 1, z + dz)
            local bad = floor == nil or not core.node_solid(floor)
            for up = 0, 4 do
                if bad then break end
                local b = core.get_block(x + dx, y + up, z + dz)
                bad = b == nil or core.node_solid(b)
            end
            if bad then
                wrong += 1
                if wrong > 4 or math.max(math.abs(dx), math.abs(dz)) < 2 then return false end
            end
        end
    end
    for up = 5, 24 do if core.node_solid(core.get_block(x, y + up, z)) then return false end end
    return true
end
local PLAY: S.Play
local glues = 0                                 -- ticks it still glues: they look at it
-- There is one meeting at a time here, and it is one of two kinds.
local function dresses(ends: boolean)
    PLAY.quiet = ends
    PLAY.holds = if ends then "miccia:cento" else "miccia:bomba"
    PLAY.notice = if ends then "Due voci, qui vicino. Stavolta nessun botto." else "Un botto, qui vicino. Indovina chi."
    PLAY.calls = if ends then { { "bruno", "sad", "Prima o poi glielo devi dire." }, { "pepe", "sad", "Domani." } } else {}
end
-- And nothing in the way of what is put together behind them.
local function open(x: number, y: number, z: number): boolean
    for _, d in { { 0, 0 }, { 3, 0 }, { -3, 0 }, { 0, 3 }, { 0, -3 } } do
        for up = 3, 12, 2 do if core.node_solid(core.get_block(math.floor(x) + d[1], y + up, math.floor(z) + d[2])) then return false end end
    end
    return true
end
local function near_feast(x: number, z: number): boolean
    local feast = chairs
    return feast ~= nil and (x - feast[1]) ^ 2 + (z - feast[2]) ^ 2 < 18 * 18
end
local function stages(p: number, x: number, y: number, z: number, dx: number, dz: number)
    dresses(last(p))
    S.stage(p, x + 0.5, y, z + 0.5, dx, dz)
    core.event.emit("maps:pin", { player = p, label = "Pepe e Bruno", x = x, z = z, colour = 3 })
end
-- There is no room where they are, and it was /evento that asked: that player is taken to a place that has it.
local function meadow(p: number, px: number, py: number, pz: number)
    for _ = 1, 40 do
        local a, far = math.random() * 2 * math.pi, math.random(24, 110)
        local x, z, y = math.floor(px + math.cos(a) * far), math.floor(pz + math.sin(a) * far), nil :: number?
        for h = math.floor(py) + 24, math.floor(py) - 24, -1 do
            if core.node_solid(core.get_block(x, h, z)) then y = h + 1 break end
        end
        if y == nil or near_feast(x, z) or core.get_block(x, y, z) ~= 0 or not flat(x, z, y) then continue end
        for turn = 0, 7 do
            local dx, dz = math.cos(turn * math.pi / 4), math.sin(turn * math.pi / 4)
            local sx, sz = math.floor(x + 0.5 + dx * 11), math.floor(z + 0.5 + dz * 11)
            local sy = floor_at(sx, y, sz)
            if sy == nil or core.node_solid(core.get_block(sx, sy + 1, sz)) then continue end
            if last(p) and not open(x - dx * 7, y, z - dz * 7) then continue end
            core.player_place(p, sx + 0.5, sy, sz + 0.5, -dx, 0, -dz)
            begged[p] = nil
            return stages(p, x, y, z, dx, dz)
        end
    end
end
local tried = 0
local function seeks()
    secs += 1
    for _, p in core.players() do
        since[p] = since[p] or secs
        if C.seen(p, "cento") and due[p] == nil then due[p] = secs + math.random(LEAST, MOST) end
        if not wants(p) or T.of(p) then continue end
        local px, py, pz = core.player_pos(p)
        local lx, _, lz = core.player_look(p)
        if px == nil or lx == nil or core.health(p) <= 0 then continue end
        -- Ahead first, then all round, then nearer and farther: a few a second.
        for _ = 1, 6 do
            tried += 1
            local a = math.atan2(lz, lx) + ({ 0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, math.pi })[tried % 8 + 1]
            local far = FAR[tried // 8 % #FAR + 1]
            local x, z = math.floor(px + math.cos(a) * far), math.floor(pz + math.sin(a) * far)
            if near_feast(x, z) then continue end
            local y = floor_at(x, math.floor(py + 0.01), z)
            if y and flat(x, z, y) then
                local dx, dz = px - x - 0.5, pz - z - 0.5
                local d = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
                if last(p) and not open(x - dx / d * 7, y, z - dz / d * 7) then continue end
                begged[p] = nil
                return stages(p, x, y, z, dx / d, dz / d)
            end
        end
        if begged[p] and secs - begged[p] >= 3 then return meadow(p, px, py, pz) end
    end
end

-- ------------------------------------------------ the end
local up = S.up
local function the_end(s: S.Show): { T.Step }
    local bx, by, bz = S.at(s, { 0.4, 0 })
    local function kneels(who: string, item: string?)
        S.looks(s, who, bx, bz, 60)
        S.act(s, who, "bom_china", item)
    end
    return S.join({
        { who = "pepe", look = "scared", say = "Ah. Sei già qui." },
        { who = "bruno", to = "pepe", look = "plain", say = "Diglielo, Pepe." },
        { who = "pepe", to = "away", look = "sad", say = "Non c'è niente da dire." },
        { who = "bruno", look = "sad", say = "La numero cento è pronta da tre giorni. Non la vuole accendere." },
        { ask = {
            { "Che cosa c'è dentro?", {
                { who = "pepe", look = "sad", say = "Un pezzo di tutte le altre. Un mattone del ponte, la crosta della torta, un petalo." },
                { who = "bruno", to = "pepe", look = "plain", say = "E una doga della botte." },
                { who = "pepe", to = "bruno", look = "sad", say = "Era un laboratorio." },
            } },
            { "Perché non la vuoi accendere?", {
                { who = "pepe", to = "away", look = "sad", say = "Perché dopo la cento non ne ho altre." },
                { who = "bruno", to = "pepe", look = "plain", say = "Dopo la cento c'è la centouno." },
            } },
        }, silent = {
            { who = "pepe", look = "sad", say = "C'è dentro un pezzo di tutte le altre. Se sbaglio questa, le ho sbagliate tutte." },
        } },
        { who = "pepe", to = "away", look = "sad", wait = 24 },
        { who = "pepe", to = "away", look = "sad", say = "Ce n'è una che non ti ho mai detto. La prova numero zero." },
        { who = "pepe", to = "away", look = "sad", say = "Il giorno che il mondo si è rotto, io avevo appena acceso una miccia." },
        { who = "pepe", to = "away", look = "sad", say = "Un botto piccolo. Poi il cielo si è aperto." },
        { who = "pepe", to = "away", look = "sad", wait = 30 },
        { who = "pepe", to = "away", look = "sad", say = "Sono stato io." },
        { who = "bruno", to = "pepe", look = "sad", wait = 36 },
        { ask = {
            { "Non sei stato tu. La leva l'ho abbassata io.", {
                { who = "pepe", look = "scared", say = "...Quale leva?" },
            } },
            { "Pepe, quel giorno c'ero anch'io.", {
                { who = "pepe", look = "scared", say = "Dove?" },
                { who = "bruno", to = "pepe", look = "plain", say = "In un laboratorio, Pepe. Con la mano su una leva." },
            } },
        }, silent = {
            { who = "bruno", to = "pepe", look = "sad", say = "Non sei stato tu. C'era una leva, e l'ha abbassata chi hai davanti." },
        } },
        { ask = {
            { "Quella della macchina. Il mondo si è rotto lì.", { { who = "bruno", to = "pepe", look = "plain", say = "Nello stesso momento." } } },
            { "Il tuo botto non c'entrava niente.", { { who = "bruno", to = "pepe", look = "plain", say = "È successo nello stesso momento, e basta." } } },
        }, silent = { { who = "bruno", to = "pepe", look = "plain", say = "Nello stesso momento." } } },
        { who = "pepe", to = "bruno", look = "scared", say = "Allora il mio cosa ha rotto?" },
        { who = "bruno", to = "pepe", look = "plain", say = "Un cespuglio. E le sopracciglia." },
        { who = "pepe", to = "bruno", look = "angry", say = "E tu lo sapevi?" },
        { who = "bruno", to = "pepe", look = "sad", say = "Te l'ho sempre detto. Non tu, Pepe." },
        { who = "pepe", to = "bruno", look = "sad", say = "Credevo che lo dicessi per farmi contento." },
        { who = "bruno", to = "pepe", look = "happy", say = "Anche." },
        { who = "pepe", to = "bruno", look = "happy", wait = 24 },
        { who = "bruno", look = "sad", say = "La tua faccia l'ho riconosciuta il primo giorno. Era quella di chi mi ha dato il congegno." },
        { who = "bruno", look = "plain", say = "Non sapevo come dirlo. Adesso lo sai." },
        { who = "pepe", look = "plain", say = "Quindi il mondo l'hai rotto tu." },
        { ask = {
            { "Sì. E adesso lo riattacchiamo.", {
                { who = "pepe", look = "happy", say = "Insieme?" },
                { who = "bruno", look = "happy", say = "Insieme." },
            } },
            { "Sì. Mi dispiace, Pepe.", {
                { who = "pepe", look = "happy", say = "Non fa niente. A me capita sempre!" },
            } },
        }, silent = { { who = "pepe", look = "happy", say = "Non fa niente. A me capita sempre!" } } },
        { who = "pepe", look = "happy", say = "Però che botto! Un giorno mi spieghi come hai fatto." },
        { who = "bruno", to = "pepe", look = "angry", say = "Pepe." },
        { who = "pepe", to = "bruno", look = "happy", say = "Prova numero cento!" },
        { who = "bruno", to = "pepe", look = "happy", say = "Cento. Giusto." },
        { who = "pepe", look = "happy", wait = 22, run = function() kneels("pepe", "miccia:cento") end },
        { who = "pepe", look = "happy", wait = 12, run = function()
            kneels("pepe")
            S.tell("cento", bx, by, bz, 1)
        end },
        { who = "pepe", to = "bruno", look = "scared", wait = 20, run = function() up(s, "pepe") end },
        { who = "pepe", to = "bruno", look = "scared", say = "Non mi dici che mi faccio male?" },
        { who = "bruno", to = "pepe", look = "happy", say = "No. Questa volta no." },
        { who = "pepe", look = "happy", say = "La miccia è lunga, basta per tre mani. Una è la tua." },
        { ask = { { "Accendi la miccia con loro.", {} } } },
        { who = "pepe", to = "bruno", look = "scared", wait = 60, run = function()
            kneels("pepe")
            kneels("bruno")
            S.after(12, function()
                S.tell("cento", bx, by, bz, 2)
                S.sound("miccia", bx, by, bz)
            end)
            S.after(32, function() up(s, "pepe") end)
            S.after(36, function() up(s, "bruno") end)
        end },
        { who = "bruno", look = "scared", wait = GLUES // 2, run = function()
            s.told = true
            glues = GLUES
            core.log("miccia: number one hundred glues")
            S.tell("incolla", s.x, s.y, s.z, s.dx, s.dz)
            S.sound("incolla", s.x, s.y + 3, s.z)
            S.act(s, "pepe", "bom_riparo")
            S.act(s, "bruno", "bom_riparo")
            S.after(44, function()
                if s.state ~= "talking" then return end
                up(s, "pepe")
                up(s, "bruno")
            end)
        end },
        { who = "pepe", to = "away", look = "happy", wait = GLUES - GLUES // 2, run = function()
            local x, y, z = S.at(s, { -AFAR, 0 })
            S.after(GLUES - GLUES // 2 - 20, function() core.storage_set("mondo", string.format("%.1f %.1f %.1f", x, y + HANGS, z)) end)
        end },
        { who = "pepe", look = "scared", say = "...Quasi?" },
        { who = "bruno", to = "pepe", look = "happy", say = "No. Niente quasi." },
        { who = "pepe", to = "bruno", look = "happy", say = "È attaccato. Bruno, è attaccato!" },
        { who = "bruno", look = "happy", say = "Un pezzo di ogni mondo. E non cade." },
        { who = "pepe", look = "plain", say = "È piccolo." },
        { who = "bruno", to = "pepe", look = "happy", say = "È il primo." },
        -- The gadget was never his: he has said so, in the test chambers, and changed the subject.
        { who = "bruno", look = "plain", wait = 30, run = function() S.act(s, "bruno", "bom_congegno") end },
        { who = "bruno", look = "sad", say = "Resta una cosa. Il congegno non era per me." },
        { who = "pepe", to = "bruno", look = "scared", say = "Lo so, che si deve scaldare. Per chi era?", run = function() up(s, "bruno") end },
        { who = "bruno", look = "happy", say = "Per chi ha la stessa faccia. Io l'ho solo tenuto in caldo.", run = function() S.act(s, "bruno", "bom_porge", B.ITEM) end },
        { who = "bruno", look = "happy", wait = 24, run = function()
            S.act(s, "bruno", "bom_porge")
            for _, p in s.with do B.gives(p) end
            S.after(12, function() up(s, "bruno") end)
        end },
        { who = "pepe", to = "bruno", look = "scared", say = "E noi come ci muoviamo?" },
        { who = "bruno", to = "pepe", look = "plain", say = "Ne ho costruito un altro. Con quello che restava delle tue bombe." },
        { who = "pepe", to = "bruno", look = "happy", say = "Di quali?" },
        { who = "bruno", to = "pepe", look = "plain", say = "Di tutte, Pepe." },
        { who = "bruno", look = "plain", say = "Il tuo apre una porta sola. Dove voleva tornare chi lo portava." },
        { who = "pepe", look = "happy", say = "Ci ho guardato dentro, una volta. È tutta liscia! Nemmeno un cubo!" },
        { ask = {
            { "È casa mia.", {
                { who = "pepe", look = "happy", say = "Allora possiamo venire? Senza bombe, promesso." },
                { who = "bruno", to = "pepe", look = "happy", say = "Fammi vedere le tasche, Pepe." },
            } },
            { "Come si usa?", {
                { who = "bruno", look = "plain", say = "Lo tieni in mano e pensi a una porta. Al resto pensa lui." },
            } },
        }, silent = {
            { who = "bruno", look = "happy", say = "Quando vuoi. La luce è accesa." },
        } },
        { who = "pepe", to = "bruno", look = "plain", say = "E adesso?" },
        { who = "bruno", to = "pepe", look = "happy", say = "Centouno." },
        { who = "pepe", to = "bruno", look = "happy", say = "Centouno!" },
        { who = "pepe", look = "happy", say = "Se senti un botto, siamo noi!" },
        { who = "bruno", look = "happy", say = "Se ne senti due, vieni." },
    } :: { T.Step })
end

-- ------------------------------------------------ and after it
local function lights(s: S.Show, black: boolean): { T.Step }
    return {
        { who = "pepe", look = "happy", wait = 34, run = function() S.lit(s) end },
        { who = "pepe", look = "scared", wait = 40, run = function()
            local x, y, z = core.mob_pos(s.actors.pepe.id)
            if x then S.bang(s, x + s.dx * 0.4, y + 0.8, z + s.dz * 0.4, black) end
        end },
    }
end
local function drawn(s: S.Show, what: string, sound: string, secs_on: number): { T.Step }
    return { { who = "pepe", look = "scared", wait = 50, run = function()
        local x, y, z = S.at(s, { 0.9, 0 })
        S.tell(what, x, y + 0.5, z, secs_on)
        S.sound(sound, x, y + 0.5, z)
    end } }
end
local AFTER: { (S.Show) -> { T.Step } } = {
    function(s)
        return S.join(S.counts(s), {
            { who = "pepe", look = "happy", say = "Adesso che so che non sono stato io, posso farne di molto più grosse!" },
            { who = "bruno", to = "pepe", look = "scared", say = "Non era quella la lezione." },
        }, lights(s, true), S.QUASI)
    end,
    function(s)
        return S.join(S.counts(s), {
            { who = "pepe", look = "happy", say = "Questa incolla le nuvole. Così piove dove dico io." },
        }, drawn(s, "fog", "vapore", 7), {
            { who = "pepe", look = "happy", say = "Visto? Una nuvola!" },
            { who = "bruno", to = "pepe", look = "plain", say = "È fumo, Pepe." },
            { who = "pepe", to = "bruno", look = "angry", say = "È una nuvola giovane." },
        } :: { T.Step })
    end,
    function(s)
        return S.join({
            { who = "pepe", look = "happy", say = "Oggi la bomba l'ha fatta Bruno!" },
        } :: { T.Step }, S.counts(s), {
            { who = "bruno", look = "plain", say = "È il compleanno di Pepe. Ci ho messo i fiori." },
        } :: { T.Step }, drawn(s, "petals", "petali", 0), {
            { ask = {
                { "Tanti auguri, Pepe!", { { who = "pepe", look = "happy", say = "Grazie! Bruno, quanti ne compio?" }, { who = "bruno", to = "pepe", look = "happy", say = "Abbastanza per i fiammiferi." } } },
                { "Bella bomba, Bruno.", { { who = "bruno", look = "happy", say = "Non fa male a nessuno. È quello il segreto." } } },
            }, silent = { { who = "bruno", to = "pepe", look = "happy", say = "Auguri, Pepe." } } },
        } :: { T.Step })
    end,
    function(s)
        return S.join({
            { who = "pepe", look = "happy", say = "Bruno mi ha detto come hai battuto quello alto. Hai piegato lo spazio!" },
            { who = "pepe", look = "happy", say = "Allora ho fatto una bomba che lo stira." },
        } :: { T.Step }, S.counts(s), drawn(s, "suck", "risucchio", 3), {
            { who = "pepe", look = "scared", say = "...Si è piegata lei." },
            { who = "bruno", to = "pepe", look = "plain", say = "La prossima la fai di cotone." },
        } :: { T.Step })
    end,
    function(s)
        return S.join(S.counts(s), {
            { who = "pepe", look = "happy", say = "Questa è senza miccia, così Bruno sta tranquillo." },
            { who = "bruno", to = "pepe", look = "plain", say = "E come si accende?" },
            { who = "pepe", look = "scared", wait = 40 },
            { who = "pepe", to = "bruno", look = "angry", say = "Lo sapevo che mancava qualcosa." },
            { who = "bruno", look = "happy", say = "La migliore di tutte." },
        } :: { T.Step })
    end,
}
local function steps(s: S.Show, _: boolean): { T.Step }
    if last(s.with[1]) then return the_end(s) end
    -- Lost it, or seen the end before there was one: Bruno has found it.
    local lost: { T.Step } = {}
    for _, p in s.with do
        if not B.has(p) then
            table.insert(lost, { who = "bruno", look = "plain", say = "Questo è tuo. Era rimasto in giro.", run = function()
                for _, q in s.with do B.gives(q) end
            end } :: T.Step)
            break
        end
    end
    return S.join(lost, AFTER[(s.number - 101) % #AFTER + 1](s), S.APRI)
end

-- The small world, told again now and then for whoever has only just come.
local due_in = 0
core.event.on("core:tick", function()
    due_in -= 1
    if due_in > 0 then return end
    due_in = 60
    local w = string.split(core.storage_get("mondo"), " ")
    local x, y, z = tonumber(w[1]), tonumber(w[2]), tonumber(w[3])
    if x and y and z then S.tell("mondo", x, y, z) end
end)

local made: S.Play = {
    place = "cento", rift = true, near = 5, holds = "miccia:bomba",
    stands = { pepe = { 0, -0.6 }, bruno = { 0, 0.6 } }, exit = { -2.4, 0 },
    calls = {}, chases = {}, steps = steps,
    wants = wants, seeks = seeks,
    every = function(s)
        glues = math.max(0, glues - 1)
        if glues == 0 or s.state ~= "talking" then return end
        local x, _, z = S.at(s, { -7, 0 })
        for _, a in s.actors do core.mob_face(a.id, x, z) end
    end,
    counts = function(there) return if last(there[1]) then 100 else C.after(there) end,
    heard_it = function(p, n)
        if n == 100 then C.ends(p) else C.heard(p, n) end
        forced[p], begged[p] = nil, nil
        due[p] = secs + (if n == 100 then FIRST else math.random(LEAST, MOST))
    end,
}
PLAY = made
return { play = made, force = function(p: number, what: string, anywhere: boolean?)
    forced[p], begged[p] = what, if anywhere then secs else nil
end }
