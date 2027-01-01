--!strict
-- parkour: a course in the sky, a run of stations along -x from the plaza a
-- player arrives on, each one a move of the engine's parkour (core.parkour):
--
--   1  a pit eight wide with a brick wall along its right: jump, and forward
--      held runs along the wall, level, for up to five nodes, then over
--   2  a wall with a hole one high: crouch at a run is a slide under it
--   3  a step two high: a jump does not reach it, a backflip does (back and
--      jump, with your back to it)
--   4  two walls two apart: jump against one and jump again to kick off it
--      to the other, higher each time, up onto the lower wall's top
--   5  a pit eighteen wide under a steel beam: the rope gun (right button)
--      hooks the beam, the swing crosses it; jump or left lets go
--   6  a pit thirty-seven wide under two beams: hook the first, let go at
--      the top of the swing and hook the second before falling
--   7  a wall along the right and one across the way at its end, over a
--      pit: run along the first and jump where it meets the second, an
--      inside corner -- the run turns onto the second, away from the first,
--      and lands round the corner
--   8  two beams round a corner: the first across the way, the second along
--      it and off to the left, which swings the line +z
--   9  three beams in an S: across, along off to the left, across again,
--      which swings the line +z and back to -x
--  10  three beams in a U: across, along off to the left, across off to the
--      right, which swings the line +z and round to +x; the way on goes back
--      west from the landing, under them
--
-- An orange pad starts every station. Fallen into the void, a player is put
-- back on the last pad they stood on. A doorway on the plaza and another at
-- the end lead back to the sandbox. Nothing is dug and nothing is built.
--
-- `side = both`: the server builds the course and keeps the pads; a player's
-- machine fires the rope.

local side    = core.side()
local serving = side ~= "client"
local drawing = side ~= "server"

local GUN = "parkour:rope_gun"

-- ===================================================================== server

if serving then
    local AIR = 0
    local function node(name: string, rgb: { number }, light: number?): number
        return core.register_node(`parkour:{name}`, rgb[1], rgb[2], rgb[3], true, light or 0, "", 0, 0, "stone")
    end
    local CONCRETE = node("concrete", { 150, 152, 150 })
    local BRICK    = node("brick", { 156, 66, 52 })
    local STEEL    = node("steel", { 70, 78, 88 })
    local HAZARD   = node("hazard", { 236, 196, 30 })
    local PAD      = node("pad", { 240, 120, 24 }, 8)
    local FRAME    = node("frame", { 34, 34, 36 })
    local LAMP     = node("lamp", { 255, 240, 200 }, 14)
    -- A level's own pieces (below): a pad that throws a body forward and up,
    -- and a slab that gives way a moment after it is stood on.
    local BOUNCE   = node("bounce", { 60, 200, 120 }, 6)
    local CRUMBLE  = node("crumble", { 150, 120, 90 })

    core.register_item(GUN, 1, "", 0, 1.0, "")
    core.register_model("parkour:rope_gun_held", "rope_gun_held.gltf")

    -- Loaded in a player's workshop too (mods/workshop, games/workshop/mods),
    -- for its blocks alone: the course is left out there.
    if string.sub(core.room(), 1, 9) == "workshop-" then
        return
    end
    core.event.emit("zones:watch", { names = "parkour:pad" })

    -- The body, and parkour on: parkour_core.

    -- Nothing of the engine's terrain: the course hangs in the sky.
    core.mapgen_core(false)

    -- The course, as boxes of cells, ends included: { x0, y0, z0, x1, y1, z1, block }.
    -- The floor's top cell is y 20 on the plaza, so a body stands at 21.
    local BOXES: { { number } } = {}
    local into = BOXES   -- where box() writes: the course, or a level being planned
    local function box(x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, b: number)
        table.insert(into, { math.min(x0, x1), math.min(y0, y1), math.min(z0, z1),
                              math.max(x0, x1), math.max(y0, y1), math.max(z0, z1), b })
    end
    -- A floor of concrete from x0 to x1 with hazard along both long edges.
    local function floor(x0: number, x1: number, y: number, z0: number, z1: number)
        box(x0, y, z0, x1, y, z1, CONCRETE)
        box(x0, y, z0, x1, y, z0, HAZARD)
        box(x0, y, z1, x1, y, z1, HAZARD)
    end
    -- A doorway one wide and two high in a black frame, its front +z (k 0)
    -- or +x (k 1) of the cell (hx, F, hz), F the first cell of air.
    local function doorway(hx: number, F: number, hz: number, plus_x: boolean)
        local function put(u: number, v: number, w: number, b: number)
            if plus_x then box(hx + w, F + v, hz + u, hx + w, F + v, hz + u, b)
            else box(hx + u, F + v, hz + w, hx + u, F + v, hz + w, b) end
        end
        for v = 0, 3 do
            for u = -2, 2 do
                put(u, v, -1, FRAME)
                local hole = u == 0 and v < 2
                put(u, v, 0, if hole then AIR elseif v == 3 and u == 0 then LAMP else FRAME)
            end
        end
    end

    -- The plaza, and the doorway home on its -z side, facing +z.
    floor(-6, 6, 20, -8, 8)
    doorway(0, 21, -7, false)

    -- 1. The wall run: a pit x -22 .. -15, eight wide -- a sprinting jump
    -- clears five -- and the brick wall along its right going -x (z -3),
    -- x -25 .. -13, five high.
    box(-25, 21, -3, -13, 25, -3, BRICK)
    floor(-14, -7, 20, -2, 2)
    floor(-40, -23, 20, -2, 2)

    -- 2. The slide: a wall across the corridor x -35 .. -32 with a hole one
    -- high at the floor, and walls either side.
    box(-35, 22, -2, -32, 25, 2, BRICK)
    box(-35, 21, -3, -32, 25, -3, BRICK)
    box(-35, 21, 3, -32, 25, 3, BRICK)

    -- 3. The backflip: a step two high, x -50 .. -41, its top 22; walled
    -- along both sides.
    box(-50, 21, -2, -41, 22, 2, CONCRETE)
    box(-50, 21, -3, -41, 24, -3, BRICK)
    box(-50, 21, 3, -41, 24, 3, BRICK)
    box(-50, 22, -2, -41, 22, -2, HAZARD)
    box(-50, 22, 2, -41, 22, 2, HAZARD)

    -- 4. The chimney: from the step's top (stand at 23), a gap two wide
    -- (z -1 .. 0) between wall A (z -2, up to 32) and wall B (z 1, up to 29),
    -- x -60 .. -51, shut at x -61. Beyond B, solid up to 29: the way on is
    -- its top, at 30.
    box(-60, 22, -1, -51, 22, 0, CONCRETE)
    box(-61, 23, -2, -51, 32, -2, BRICK)
    box(-61, 23, -1, -61, 32, 0, BRICK)
    box(-60, 23, 1, -51, 29, 1, BRICK)
    -- Eight wide, so a last kick off A that carries over B lands on it.
    box(-60, 23, 2, -51, 29, 8, CONCRETE)
    box(-70, 29, 1, -61, 29, 8, CONCRETE)
    box(-70, 29, 1, -61, 29, 1, HAZARD)
    box(-70, 29, 8, -51, 29, 8, HAZARD)

    -- 5. The rope: a pit x -88 .. -71 under a steel beam at 42, x -81 .. -78,
    -- on two posts out at the sides; the far side x -101 .. -89.
    box(-81, 42, -6, -78, 43, 9, STEEL)
    box(-80, 20, -6, -79, 41, -6, STEEL)
    box(-80, 20, 9, -79, 41, 9, STEEL)
    box(-101, 29, 0, -89, 29, 5, CONCRETE)
    box(-101, 29, 0, -89, 29, 0, HAZARD)
    box(-101, 29, 5, -89, 29, 5, HAZARD)
    -- A crane's arm over that side's edge, off the way: what two who fall there are caught from (mods/miccia/parkour.luau).
    box(-99, 38, 6, -93, 38, 6, STEEL)
    box(-99, 24, 6, -99, 37, 6, STEEL)
    box(-98, 37, 6, -98, 37, 6, STEEL)

    -- The tower (the trial for the Chiave della Vetta, mods/keys): the five
    -- moves again, one after another and climbing, from the rope's landing to
    -- a summit at 53. Each station is one of the five above, moved: the same
    -- cells, so the same jumps reach. A corridor five wide centred on zc,
    -- going -x from xs with its floor at F; each returns where the next starts.
    local function chimney(xs: number, F: number, zc: number): (number, number)
        box(xs - 9, F, zc - 1, xs, F, zc, CONCRETE)
        box(xs - 10, F + 1, zc - 2, xs, F + 10, zc - 2, BRICK)
        box(xs - 10, F + 1, zc - 1, xs - 10, F + 10, zc, BRICK)
        box(xs - 9, F + 1, zc + 1, xs, F + 7, zc + 1, BRICK)
        box(xs - 9, F, zc + 2, xs, F + 7, zc + 8, CONCRETE)
        floor(xs - 19, xs - 11, F + 7, zc - 2, zc + 8)
        box(xs - 10, F + 7, zc + 1, xs - 10, F + 7, zc + 8, CONCRETE)
        return xs - 20, F + 7
    end
    local function wallrun(xs: number, F: number, zc: number): (number, number)
        floor(xs - 14, xs - 9, F, zc - 2, zc + 2)
        box(xs - 10, F + 1, zc - 3, xs + 2, F + 5, zc - 3, BRICK)
        return xs - 15, F
    end
    local function backflip(xs: number, F: number, zc: number): (number, number)
        floor(xs - 4, xs, F, zc - 2, zc + 2)
        box(xs - 14, F + 1, zc - 2, xs - 5, F + 2, zc + 2, CONCRETE)
        box(xs - 14, F + 1, zc - 3, xs - 5, F + 4, zc - 3, BRICK)
        box(xs - 14, F + 1, zc + 3, xs - 5, F + 4, zc + 3, BRICK)
        return xs - 15, F + 2
    end
    local function slide(xs: number, F: number, zc: number): (number, number)
        floor(xs - 9, xs, F, zc - 2, zc + 2)
        box(xs - 6, F + 2, zc - 2, xs - 3, F + 5, zc + 2, BRICK)
        box(xs - 6, F + 1, zc - 3, xs - 3, F + 5, zc - 3, BRICK)
        box(xs - 6, F + 1, zc + 3, xs - 3, F + 5, zc + 3, BRICK)
        return xs - 10, F
    end
    local function beam(x: number, F: number, zc: number)
        box(x - 3, F + 13, zc - 6, x, F + 14, zc + 9, STEEL)
        box(x - 2, F - 9, zc - 6, x - 1, F + 12, zc - 6, STEEL)
        box(x - 2, F - 9, zc + 9, x - 1, F + 12, zc + 9, STEEL)
    end
    local function rope(xs: number, F: number, zc: number): (number, number)
        beam(xs - 8, F, zc)
        floor(xs - 31, xs - 19, F, zc - 2, zc + 2)
        return xs - 32, F
    end
    -- Two of the rope's beams, the second where the first's swing lands, and
    -- the landing as far past it.
    local function rope2(xs: number, F: number, zc: number): (number, number)
        beam(xs - 8, F, zc)
        beam(xs - 27, F, zc)
        floor(xs - 50, xs - 38, F, zc - 2, zc + 2)
        return xs - 51, F
    end
    -- Beams in a line that turns. Laid out as they were tried, in the engine's
    -- physics with the body looking at the next beam (the keys pump the
    -- swing the way it looks), by search over when each rope is shot and let
    -- go: from the takeoff at xs, each beam { u, w, along } at xs + u - 1,
    -- zc + w -- across the way (along z) or along it (x) -- 16 long, 4 wide,
    -- its underside at F + 13, on two posts at its ends.
    local function beams(xs: number, F: number, zc: number, list: { { any } })
        for _, b in list do
            local cx, cz = xs + math.floor(b[1]) - 1, zc + math.floor(b[2])
            if b[3] then
                box(cx - 8, F + 13, cz - 2, cx + 7, F + 14, cz + 1, STEEL)
                box(cx - 8, F - 9, cz - 1, cx - 8, F + 12, cz, STEEL)
                box(cx + 7, F - 9, cz - 1, cx + 7, F + 12, cz, STEEL)
            else
                box(cx - 2, F + 13, cz - 8, cx + 1, F + 14, cz + 7, STEEL)
                box(cx - 1, F - 9, cz - 8, cx, F + 12, cz - 8, STEEL)
                box(cx - 1, F - 9, cz + 7, cx, F + 12, cz + 7, STEEL)
            end
        end
    end
    -- Two round a corner: 1392 of 8464 timings land; the first beam alone, none.
    local function rope_corner(xs: number, F: number, zc: number): (number, number, number)
        beams(xs, F, zc, { { -9.5, 0.5, false }, { -25, 11, true } })
        floor(xs - 30, xs - 22, F, zc + 21, zc + 31)
        floor(xs - 42, xs - 31, F, zc + 24, zc + 28)
        return xs - 43, F, zc + 26
    end
    -- Three in an S: 337 of 4096 land; the first two alone, none.
    local function rope_s(xs: number, F: number, zc: number): (number, number, number)
        beams(xs, F, zc, { { -9.5, 0.5, false }, { -25, 11, true }, { -41, 21, false } })
        floor(xs - 64, xs - 52, F, zc + 18, zc + 24)
        return xs - 65, F, zc + 21
    end
    -- Three in a U: 358 of 4096 land; the first two alone, none. The landing
    -- faces +x, and the way on goes back west from it.
    local function rope_u(xs: number, F: number, zc: number): (number, number, number)
        beams(xs, F, zc, { { -9.5, 0.5, false }, { -25, 11, true }, { -13, 25, false } })
        floor(xs - 4, xs + 8, F, zc + 22, zc + 28)
        floor(xs - 26, xs - 5, F, zc + 23, zc + 27)
        return xs - 27, F, zc + 25
    end
    -- Round an inside corner (core.parkour: a run stopped by a wall across
    -- its way turns onto it at a jump): the takeoff, the first wall along the
    -- right (zc - 3) from beside it to the second, across the way at xs - 10;
    -- the landing round the corner, past the second wall's end, and the way
    -- on from there five further +z. Tried in the engine's physics: jumped at
    -- the takeoff's edge or two before it, the run meets the corner inside its
    -- five nodes and lands at zc + 6.
    local function corner(xs: number, F: number, zc: number): (number, number, number)
        floor(xs - 4, xs, F, zc - 2, zc + 2)
        box(xs - 10, F + 1, zc - 3, xs - 2, F + 5, zc - 3, BRICK)
        box(xs - 10, F + 1, zc - 2, xs - 10, F + 5, zc + 2, BRICK)
        floor(xs - 9, xs - 4, F, zc + 3, zc + 8)
        floor(xs - 21, xs - 10, F, zc + 3, zc + 7)
        return xs - 22, F, zc + 5
    end

    -- 6 and 7 on from the rope's landing (z 0 .. 5): the two beams, then the
    -- corner, which leaves the way five further +z; the tower from there.
    floor(-102, -102, 29, 0, 4)
    local cx = rope2(-102, 29, 2)
    floor(cx, cx, 29, 0, 4)
    local CORNER = { cx + 1, 29, 2 }
    local tx, tf, tz = corner(cx, 29, 2)
    -- 8 and 9: the beams round a corner, then in an S.
    floor(tx, tx, tf, tz - 2, tz + 2)
    local ROPE_CORNER = { tx + 1, tf, tz }
    tx, tf, tz = rope_corner(tx, tf, tz)
    floor(tx, tx, tf, tz - 2, tz + 2)
    local ROPE_S = { tx + 1, tf, tz }
    tx, tf, tz = rope_s(tx, tf, tz)
    -- 10: the beams in a U.
    floor(tx, tx, tf, tz - 2, tz + 2)
    local ROPE_U = { tx + 1, tf, tz }
    tx, tf, tz = rope_u(tx, tf, tz)
    local TOWER: { { number } } = {}   -- each station's start: { x, floor, z }
    for _, station in { chimney, wallrun, backflip, chimney, slide, rope, chimney } do
        table.insert(TOWER, { tx + 1, tf, tz })
        floor(tx, tx, tf, tz - 2, tz + 2)
        tx, tf = station(tx, tf, tz)
    end
    -- The summit, its key pad, and the doorway home.
    floor(tx - 10, tx, tf, tz - 2, tz + 2)
    local SUMMIT = { tx - 4, tf, tz }
    doorway(tx - 10, tf + 1, tz, true)

    -- The pads, where a fall puts a player back: { x, y the floor, z }.
    local PADS: { { number } } = {
        { 0, 20, 2 }, { -27, 20, 0 }, { -40, 20, 0 }, { -53, 22, 0 }, { -67, 29, 2 }, { -92, 29, 2 }, CORNER,
        ROPE_CORNER, ROPE_S, ROPE_U,
    }
    for _, t in TOWER do table.insert(PADS, t) end
    table.insert(PADS, SUMMIT)
    for _, p in PADS do
        box(p[1], p[2], p[3], p[1], p[2], p[3], PAD)
    end
    -- Said to a player standing on each pad: what the next station wants.
    local HINTS = {
        "Corsa sul muro: rincorsa, salta accanto al muro di mattoni e tieni avanti (fino a 5 blocchi).",
        "Scivolata: corri e premi crouch per passare sotto il blocco.",
        "Capriola all'indietro: dai le spalle al gradino, tieni indietro e salta.",
        "Salto dal muro: salta contro un muro e risalta per rimbalzare sull'altro, sempre più su.",
        "Rope gun: tasto destro sulla trave d'acciaio per agganciarti, avanti per oscillare, salto per staccarti.",
        "Doppia corda: aggancia la prima trave, staccati in alto e aggancia la seconda prima di cadere.",
        "Corsa sull'angolo: corri sul muro a destra; quando arrivi al muro di fronte salta (anche un attimo prima), e la corsa gira.",
        "Corda ad angolo: dalla prima trave guarda la seconda, a sinistra; la seconda ti gira verso l'approdo.",
        "Corda a S: tre travi, la seconda a sinistra e la terza di nuovo dritta; guarda sempre la prossima.",
        "Corda a U: tre travi, la seconda a sinistra e la terza a destra, che ti riporta indietro; poi la strada torna a ovest.",
        "La torre: sette prove in salita, in cima la Chiave della Vetta. 1/7: il camino, salta da un muro all'altro.",
        "Torre 2/7: corsa sul muro.",
        "Torre 3/7: capriola all'indietro sul gradino.",
        "Torre 4/7: di nuovo il camino, piu' in alto.",
        "Torre 5/7: scivolata.",
        "Torre 6/7: la corda.",
        "Torre 7/7: l'ultimo camino.",
        "La cima.",
    }

    local function apply(list: { { number } }, ctx: any)
        for _, b in list do
            local x0, x1 = math.max(b[1], ctx.min_x), math.min(b[4], ctx.max_x)
            local z0, z1 = math.max(b[3], ctx.min_z), math.min(b[6], ctx.max_z)
            if x0 <= x1 and z0 <= z1 then
                for x = x0, x1 do
                    for z = z0, z1 do
                        for y = b[2], b[5] do
                            core.set_block(x, y, z, b[7])
                        end
                    end
                end
            end
        end
    end

    -- ============================================================ levels
    --
    -- A survival site's level (mods/keys: keys:level), in its slot's square
    -- from (ox, oz): the stations above as pieces, plus plain jumps and
    -- pillars, shuffled by the site's seed, 3 + d of them, climbing -x from a
    -- start floor at LF. The body's numbers (parkour_core: jump 8, gravity
    -- 25, sprint 8) make a level jump 5.1 nodes and one a node up 3.8; a
    -- gap here is at most 60% of that at d 1 and 85% at d 10. A pad starts
    -- each piece. The summit's pad says the level is done; past it a doorway
    -- (a portal of this world, core.portal_open) leads down to the start,
    -- by the block whose far side hides the way out: a niche 12 behind where
    -- they began, behind two cells of concrete under a dark lamp.
    local LF = 30
    type Plan = { boxes: { { number } }, pads: { { number } }, hints: { string }, start: { number },
                  back: { number }, exit: { number }, top: { number }, bounces: { [string]: { number } },
                  zoned: boolean? }
    local PLANS: { [number]: Plan } = {}

    -- A fresh site's level of the approved parkour zones instead, when there
    -- are any (mods/zones, built in a player's workshop), 3 + d of them, its
    -- lowest layer at LF: in at the "start" marker, the way out in a block of
    -- concrete beside it, every pad laid (parkour:pad) a place a fall comes
    -- back to, nearest the start first, and the "exit" marker the summit --
    -- reached, the level is done and a doorway from there leads down to the
    -- start. Bounce pads and slabs that give way work as everywhere here (a
    -- bounce pad with no landing of its own throws the way the body looks).
    -- Kept as "zslot:N": the start, the summit and the pads, each "x y z".
    local function zoned_plan(text: string): Plan?
        local parts = string.split(text, ";")
        if #parts < 2 then return nil end
        local function at(t: string): { number }
            local x, y, z = string.match(t, "(-?%d+) (-?%d+) (-?%d+)")
            return { tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0 }
        end
        local st, top = at(parts[1]), at(parts[2])
        local plan: Plan = { boxes = {}, pads = { st }, hints = { "Il percorso comincia qui; la cima ti riportera' qui." },
                             start = st, back = { st[1] + 2, st[2] + 1, st[3] + 3 },
                             exit = { st[1] + 6, st[2] + 1, st[3] }, top = { top[1], top[2] + 1, top[3] },
                             bounces = {}, zoned = true }
        for i = 3, #parts do
            if parts[i] ~= "" then
                table.insert(plan.pads, at(parts[i]))
                table.insert(plan.hints, "Un punto di partenza.")
            end
        end
        table.insert(plan.pads, top)
        table.insert(plan.hints, "La cima. Una porta riporta giu'.")
        return plan
    end

    local function lcg(seed: number): () -> number
        local st = seed % 2147483647
        if st <= 0 then st += 2147483646 end
        return function()
            st = (st * 48271) % 2147483647
            return st / 2147483647
        end
    end

    local function plan_of(slot: number): Plan?
        local hit = PLANS[slot]
        if hit then return hit end
        local zp = zoned_plan(core.storage_get(`zslot:{slot}`))
        if zp ~= nil then
            PLANS[slot] = zp
            return zp
        end
        local d, seed = string.match(core.storage_get(`slot:{slot}`), "(%d+) (%d+)")
        if d == nil then return nil end
        local dd, rnd = tonumber(d) or 1, lcg((tonumber(seed) or 1) + slot * 7919)
        local ox, oz = 8192 + (slot % 16) * 2048 + 1024, (slot // 16) * 2048 + 1024
        local plan: Plan = { boxes = {}, pads = {}, hints = {}, start = { ox + 2, LF, oz },
                             back = { ox + 6, LF + 1, oz + 3 }, exit = { ox + 12, LF + 1, oz }, top = {},
                             bounces = {} }
        into = plan.boxes
        local reach = 0.6 + 0.25 * (dd - 1) / 9
        local flat, up = math.max(2, math.floor(5.1 * reach)), math.max(2, math.floor(3.8 * reach))

        -- The start: a floor from the first piece to past the niche, the
        -- niche in a block of concrete (its hole at exit, facing +x).
        floor(ox - 6, ox + 20, LF, oz - 4, oz + 4)
        box(ox + 10, LF + 1, oz - 2, ox + 13, LF + 4, oz + 2, CONCRETE)
        box(ox + 12, LF + 1, oz, ox + 12, LF + 2, oz, AIR)
        box(ox + 11, LF + 1, oz, ox + 11, LF + 2, oz, FRAME)

        -- The pieces: a plain jump, a jump a node up, three pillars apart.
        local function jump(xs: number, F: number, zc: number): (number, number)
            local n = 2 + math.floor(rnd() * (flat - 1))
            floor(xs - 2, xs, F, zc - 2, zc + 2)
            floor(xs - 6 - n, xs - 3 - n, F, zc - 2, zc + 2)
            return xs - 7 - n, F
        end
        local function step(xs: number, F: number, zc: number): (number, number)
            local n = 1 + math.floor(rnd() * up)
            floor(xs - 2, xs, F, zc - 2, zc + 2)
            floor(xs - 6 - n, xs - 3 - n, F + 1, zc - 2, zc + 2)
            return xs - 7 - n, F + 1
        end
        local function pillars(xs: number, F: number, zc: number): (number, number)
            floor(xs - 2, xs, F, zc - 2, zc + 2)
            local x = xs - 2
            for _ = 1, 3 do
                x -= 1 + math.floor(rnd() * (flat - 1))
                box(x, F, zc, x, F, zc, CONCRETE)
            end
            floor(x - 1 - flat // 2 - 4, x - 1 - flat // 2, F, zc - 2, zc + 2)
            return x - flat // 2 - 6, F
        end
        -- A bounce pad at the end of the takeoff, and where it throws to: the
        -- middle of a floor 3 higher and 8 to 12 on. Each pad cell keeps its
        -- landing (plan.bounces): the throw is aimed there from wherever the
        -- body touched the pad. (The shape is the one levels already saved
        -- were built with: no new rnd() draw, no new sizes.)
        local function bounce(xs: number, F: number, zc: number): (number, number)
            floor(xs - 2, xs, F, zc - 2, zc + 2)
            box(xs - 2, F, zc - 1, xs - 2, F, zc + 1, BOUNCE)
            floor(xs - 14, xs - 10, F + 3, zc - 2, zc + 2)
            for z = zc - 1, zc + 1 do
                plan.bounces[`{xs - 2},{F},{z}`] = { xs - 12 + 0.5, F + 4, zc + 0.5 }
            end
            return xs - 15, F + 3
        end
        -- Slabs over a gap that give way under a body (and come back).
        local function crumble(xs: number, F: number, zc: number): (number, number)
            floor(xs - 2, xs, F, zc - 2, zc + 2)
            local x = xs - 2
            for _ = 1, 3 + math.floor(rnd() * 2) do
                x -= 2
                box(x, F, zc - 1, x, F, zc + 1, CRUMBLE)
            end
            floor(x - 6, x - 2, F, zc - 2, zc + 2)
            return x - 7, F
        end
        local PIECES: { { any } } = {
            { jump, "Un salto: prendi la rincorsa." },
            { step, "Un salto verso l'alto." },
            { pillars, "Pilastri: un blocco alla volta." },
            { wallrun, "Corsa sul muro: salta accanto al muro e tieni avanti." },
            { slide, "Scivolata: corri e premi crouch." },
            { backflip, "Capriola: spalle al gradino, indietro e salta." },
            { chimney, "Il camino: salta da un muro all'altro." },
            { rope, "La corda: tasto destro sulla trave." },
            { bounce, "Il pad verde ti lancia in alto: prendi la rincorsa." },
            { crumble, "Le lastre cedono sotto i piedi: non fermarti." },
            { rope2, "Doppia corda: dalla prima trave staccati in alto e aggancia la seconda." },
            { corner, "Corsa sull'angolo: muro a destra, arrivato al muro di fronte salta." },
            { rope_corner, "Corda ad angolo: dalla prima trave guarda la seconda, a sinistra." },
            { rope_s, "Corda a S: tre travi; guarda sempre la prossima." },
            { rope_u, "Corda a U: tre travi, l'ultima ti riporta indietro; guarda sempre la prossima." },
        }
        -- The easy three first at d 1 and 2; every piece once before any twice.
        local count = math.min(12, 3 + dd)
        local order = {}
        local pool = {}
        while #order < count do
            if #pool == 0 then
                for i = 1, (if dd <= 2 then 3 elseif dd <= 4 then 6 elseif dd <= 6 then 9 else #PIECES) do
                    table.insert(pool, i)
                end
            end
            table.insert(order, table.remove(pool, 1 + math.floor(rnd() * #pool)))
        end
        local tx, tf, tz = ox - 7, LF, oz
        floor(tx - 1, tx, tf, tz - 2, tz + 2)
        for _, i in order do
            local piece = PIECES[i]
            table.insert(plan.pads, { tx + 1, tf, tz })
            table.insert(plan.hints, piece[2])
            local fn = piece[1] :: (number, number, number) -> (number, number, number?)
            local nz
            tx, tf, nz = fn(tx, tf, tz)
            tz = nz or tz
            floor(tx, tx, tf, tz - 2, tz + 2)
        end
        floor(tx - 10, tx, tf, tz - 2, tz + 2)
        table.insert(plan.pads, { tx - 4, tf, tz })
        table.insert(plan.hints, "La cima. La porta davanti riporta giu'.")
        -- The two doorways of the way down, both facing +x: one at the summit's
        -- end, one on the start floor by the niche's block.
        doorway(tx - 9, tf + 1, tz, true)
        doorway(plan.back[1], plan.back[2], plan.back[3], true)
        plan.top = { tx - 9, tf + 1, tz }
        core.log(`parkour: slot {slot}, d {dd}: {count} pieces, the summit's pad at {tx - 4} {tf} {tz}`)
        table.insert(plan.pads, 1, plan.start)
        table.insert(plan.hints, 1, "Il percorso va verso ovest; la cima ti riportera' qui.")
        for _, p in plan.pads do box(p[1], p[2], p[3], p[1], p[2], p[3], PAD) end
        into = BOXES
        PLANS[slot] = plan
        return plan
    end

    -- Which level each player here is in.
    local level_slot: { [number]: number } = {}
    local function begin(player: number, slot: number)
        local plan = plan_of(slot)
        if plan == nil then return end
        local ev = { player = player, slot = slot }
        level_slot[ev.player] = ev.slot
        local s = plan.start
        core.player_place(ev.player, s[1] + 0.5, s[2] + 1, s[3] + 0.5, -1, 0, 0)
        core.player_spawn(ev.player, s[1] + 0.5, s[2] + 1, s[3] + 0.5, true)
        local e = plan.exit
        core.event.emit("keys:start", { player = ev.player, slot = ev.slot, ex = e[1], ey = e[2], ez = e[3] })
    end

    -- A site's level: the one it had, or a fresh one of zones (else the
    -- pieces above, as before).
    type Laying = { player: number, slot: number, d: number, seed: number, start: { number }?, top: { number }?,
                    pads: { { number } } }
    local laying: { [string]: Laying } = {}
    core.event.on("keys:level", function(ev)
        ev.cancel = true
        if core.storage_get(`slot:{ev.slot}`) ~= "" or core.storage_get(`zslot:{ev.slot}`) ~= "" then
            begin(ev.player, ev.slot)
            return
        end
        local tag = `site {ev.slot}`
        if laying[tag] then return end
        laying[tag] = { player = ev.player, slot = ev.slot, d = ev.d, seed = ev.seed, pads = {} }
        local ox, oz = 8192 + (ev.slot % 16) * 2048 + 1024, (ev.slot // 16) * 2048 + 1024
        core.event.emit("zones:lay", { tag = tag, world = "parkour", owner = "", x = ox, y = LF, z = oz,
                                       seed = ev.seed, d = ev.d, count = math.min(12, 3 + ev.d) })
    end)
    core.event.on("zones:block", function(ev)
        local l = laying[ev.tag]
        if l ~= nil and ev.name == "parkour:pad" then table.insert(l.pads, { ev.x, ev.y, ev.z }) end
    end)
    core.event.on("zones:mark", function(ev)
        local l = laying[ev.tag]
        if l == nil then return end
        if ev.kind == "start" then
            l.start = { ev.x, ev.y - 1, ev.z }
        elseif ev.kind == "exit" then
            l.top = { ev.x, ev.y - 1, ev.z }
        end
    end)
    -- a slip is paid in time here: everybody comes in cushioned boots (mods/falls)
    core.event.on("core:world_ready", function() pcall(core.event.emit, "falls:shod", {}) end)
    core.event.on("zones:laid", function(ev)
        local l = laying[ev.tag]
        if l == nil then return end
        laying[ev.tag] = nil
        if ev.pieces == 0 then
            core.storage_set(`slot:{l.slot}`, `{l.d} {l.seed}`)
            begin(l.player, l.slot)
            return
        end
        local st = l.start or { ev.x1 + 2, ev.y1, ev.z1 + 2 }
        local top = l.top or { ev.x2 - 2, ev.y1, ev.z2 - 2 }
        -- The pads nearest the start first; the start and the summit are pads too.
        table.sort(l.pads, function(a: { number }, b: { number }): boolean
            return (a[1] - st[1]) ^ 2 + (a[3] - st[3]) ^ 2 < (b[1] - st[1]) ^ 2 + (b[3] - st[3]) ^ 2
        end)
        local text = { `{st[1]} {st[2]} {st[3]}`, `{top[1]} {top[2]} {top[3]}` }
        for _, p in l.pads do table.insert(text, `{p[1]} {p[2]} {p[3]}`) end
        core.storage_set(`zslot:{l.slot}`, table.concat(text, ";"))
        local plan = plan_of(l.slot) :: Plan
        core.set_block(st[1], st[2], st[3], PAD)
        core.set_block(top[1], top[2], top[3], PAD)
        -- The way out: a block of concrete east of the start, its hole facing
        -- +x behind a frame (mods/keys).
        local e = plan.exit
        for x = e[1] - 2, e[1] + 1 do
            for z = e[3] - 2, e[3] + 2 do
                for y = e[2], e[2] + 3 do core.set_block(x, y, z, CONCRETE) end
            end
        end
        core.set_block(e[1], e[2], e[3], AIR)
        core.set_block(e[1], e[2] + 1, e[3], AIR)
        core.set_block(e[1] - 1, e[2], e[3], FRAME)
        core.set_block(e[1] - 1, e[2] + 1, e[3], FRAME)
        core.log(`parkour: slot {l.slot}'s level of zones, {ev.pieces} piece(s), {#plan.pads} pad(s)`)
        begin(l.player, l.slot)
    end)

    core.register_mapgen("parkour:course", function(ctx)
        apply(BOXES, ctx)
        if ctx.min_x >= 8192 then
            local plan = plan_of((ctx.min_x - 8192) // 2048 + 16 * (ctx.min_z // 2048))
            if plan then apply(plan.boxes, ctx) end
        end
    end)

    -- Portal 0 in the plaza's doorway (facing +z, the spawn four in front of
    -- it), portal 1 in the last one (facing +x).
    core.set_portal(0, 0.5, 22, -6.4)
    -- At the top of the tower (the doorway built above, its front +x).
    core.set_portal(1, tx - 9.4, tf + 2, tz + 0.5)

    core.event.on("core:pre_break", function(ev)
        ev.cancel = true
    end)
    core.event.on("core:pre_place", function(ev)
        ev.cancel = true
    end)

    -- Every player's last pad, and the rope gun handed to whoever arrives.
    local reached: { [number]: number } = {}
    -- A level's bounce pads and slabs: when a body may be thrown again, and
    -- the slabs giving way ("x,y,z" -> when they go; gone ones come back 4 s on).
    local thrown: { [number]: number } = {}
    local giving: { [string]: number } = {}
    local gone: { [string]: number } = {}
    local clock = 0.0
    core.event.on("core:tick", function(ev)
        clock += ev.dt
        for key, at in giving do
            if clock >= at then
                local x, y, z = string.match(key, "(-?%d+),(-?%d+),(-?%d+)")
                core.set_block(tonumber(x) :: number, tonumber(y) :: number, tonumber(z) :: number, AIR)
                giving[key], gone[key] = nil, clock + 4
            end
        end
        for key, at in gone do
            if clock >= at then
                local x, y, z = string.match(key, "(-?%d+),(-?%d+),(-?%d+)")
                core.set_block(tonumber(x) :: number, tonumber(y) :: number, tonumber(z) :: number, CRUMBLE)
                gone[key] = nil
            end
        end
        local here: { [number]: boolean } = {}
        for _, p in core.players() do
            here[p] = true
            local x, y, z = core.player_pos(p)
            if x == nil then continue end
            local slot = level_slot[p]
            local plan = if slot then plan_of(slot) else nil
            local pads = if plan then plan.pads else PADS
            local under = core.get_block(math.floor(x), math.floor(y - 0.1) , math.floor(z))
            if under == BOUNCE and (thrown[p] or 0) < clock then
                -- Aimed: up to 1.5 over the higher of here and the landing,
                -- then down onto its middle (kept in the lane across it). A
                -- pad with no landing throws the way the body looks.
                local to = if plan then plan.bounces[`{math.floor(x)},{math.floor(y - 0.1)},{math.floor(z)}`] else nil
                local G = 25
                if to then
                    local tz = math.clamp(z, to[3] - 1.5, to[3] + 1.5)
                    -- 16 m/s up at most (player_launch) reaches 5.1 higher.
                    local apex = math.min(math.max(y, to[2]) + 1.5, y + 5.1)
                    local vy = math.sqrt(2 * G * (apex - y))
                    local t = vy / G + math.sqrt(2 * (apex - to[2]) / G)
                    local vx, vz = math.clamp((to[1] - x) / t, -16, 16), math.clamp((tz - z) / t, -16, 16)
                    core.player_launch(p, vx, vy, vz, t + 0.3)
                    thrown[p] = clock + t
                else
                    local dx, _, dz = core.player_look(p)
                    local l = math.max(0.01, math.sqrt((dx or 0) ^ 2 + (dz or 0) ^ 2))
                    core.player_launch(p, (dx or 0) / l * 10, 13, (dz or 0) / l * 10, 1.2)
                    thrown[p] = clock + 0.8
                end
            elseif under == CRUMBLE then
                local key = `{math.floor(x)},{math.floor(y - 0.1)},{math.floor(z)}`
                if giving[key] == nil then giving[key] = clock + 0.6 end
            end
            if reached[p] == nil then
                reached[p] = 1
                -- Exactly one, however many they came with.
                core.take_item(p, GUN, 99)
                core.give_item(p, GUN, 1)
                core.notice(p, if plan then plan.hints[1] else HINTS[1])
            end
            for i, pad in pads do
                if i ~= reached[p] and math.abs(x - (pad[1] + 0.5)) < 1.2 and math.abs(z - (pad[3] + 0.5)) < 1.2
                    and math.abs(y - (pad[2] + 1)) < 0.6 then
                    reached[p] = i
                    core.notice(p, if plan then plan.hints[i] else HINTS[i])
                    if i == #pads and plan and slot then
                        -- A level's summit: done; the doorway past it leads
                        -- down to the start, where the way out has opened.
                        core.log(`parkour: {core.player_name(p)} reached the summit of slot {slot}`)
                        core.event.emit("keys:cleared", { player = p, slot = slot })
                        -- Opened only now, a portal leading both ways: before,
                        -- the start's doorway would have been the way up. The
                        -- same centre is the same portal, so a second time
                        -- opens nothing new.
                        local t, b = plan.top, plan.back
                        local t_portal = core.portal_open(t[1] + 0.5, t[2] + 1, t[3] + 0.5, 1, 1, 0, 0.5, 1.0)
                        local b_portal = core.portal_open(b[1] + 0.5, b[2] + 1, b[3] + 0.5, 1, 1, 0, 0.5, 1.0)
                        if t_portal >= 0 and b_portal >= 0 then core.portal_link(t_portal, b_portal) end
                        reached[p] = 1
                    elseif i == #pads then
                        -- The summit: the trial passed, its key on the altar (mods/keys).
                        core.event.emit("keys:earned", { player = p, key = "parkour" })
                    end
                end
            end
            if y < 12 or (plan and y < LF - 12) then
                local pad = pads[reached[p]]
                core.player_place(p, pad[1] + 0.5, pad[2] + 1, pad[3] + 0.5, -1, 0, 0)
            end
        end
        for p in reached do
            if not here[p] then
                reached[p] = nil
                level_slot[p] = nil
            end
        end
    end)

    core.command("parkour", "<1..18|tower 1..7|summit> -- jump to a parkour pad", "admin")
    core.event.on("core:command", function(ev)
        if ev.name ~= "parkour" then return end
        local w = string.split(string.gsub(ev.args, "^%s+", ""), " ")
        local verb = string.lower(w[1] or "")
        local slot = level_slot[ev.player]
        local plan = if slot then PLANS[slot] else nil
        local pads = if plan then plan.pads else PADS
        local idx: number? = nil
        if verb == "summit" then
            idx = #pads
        elseif verb == "tower" and not plan then
            local k = tonumber(w[2])
            if k and k >= 1 and k <= #TOWER then idx = (#PADS - #TOWER - 1) + math.floor(k) end
        else
            local k = tonumber(verb)
            if k and k >= 1 and k <= #pads then idx = math.floor(k) end
        end
        if idx == nil then
            core.chat(ev.player, `/parkour <1..{#pads}|tower 1..{#TOWER}|summit>`)
            return
        end
        local pad = pads[idx :: number]
        reached[ev.player] = idx
        core.player_place(ev.player, pad[1] + 0.5, pad[2] + 1, pad[3] + 0.5, -1, 0, 0)
    end)
end

-- ================================================================ the player

if drawing then
    -- The rope gun in the hand: right shoots the rope, left lets go. Both
    -- buttons are the gun's while it is held: never a dig or a blow.
    core.event.on("core:input", function(ev)
        if core.held_item(1) ~= GUN then return end
        if ev.action == "mouse_right" then
            ev.cancel = true
            core.rope(true)
        elseif ev.action == "mouse_left" then
            ev.cancel = true
            core.rope(false)
        end
    end)
end
