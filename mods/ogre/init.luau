--!strict
-- ogre: l'Orco Tarantolone, the sandbox's dancing boss (docs/SPOSI_E_ORCO.it.md). For now only his body and his
-- dances, to see them in a world: /orco puts him in front of you and he dances his round -- two bars of tarantella,
-- the bow, three bars of valzer, the bow -- until /orco via. The fight, the ruined village and the mayor come later.
--
-- His model is tools/creature_cubes.py's (`ogre`: creatures_ogre.py, ogre_clips.py), cubes of 10 cm, 10 m tall,
-- facing -z as a mod's entity does. Its clips: idle, walk, valzer (6 s), tarantella (4 s, a stamp at 1.5 and
-- 3.5), inchino (3 s, once), stordito (2 s).

local MODEL = core.register_model("ogre:ogre", "ogre.gltf")
local KIND = "ogre:ogre"
core.ecs.component(KIND, { "hp" })
core.command("orco", "[tarantella|valzer|inchino|stordito|idle|giro|via] -- l'orco che balla, per provarlo", "admin")

-- His round: the clip and how long it plays.
local ROUND: { { clip: string, secs: number } } = {
    { clip = "tarantella", secs = 8.0 }, { clip = "inchino", secs = 3.0 },
    { clip = "valzer", secs = 12.0 }, { clip = "inchino", secs = 3.0 },
}
local CLIPS = { tarantella = true, valzer = true, inchino = true, stordito = true, idle = true, walk = true }

local ogre = 0
local fixed: string? = nil      -- a clip asked for by name, played on and on; nil: the round
local step, left = 1, 0.0

local function play(name: string)
    if ogre ~= 0 then core.ecs.clip(ogre, name) end
end

local function face(x: number, z: number, px: number, pz: number)
    -- yaw 0 looks towards -z (core.ecs.set "yaw"): turned to look at (px, pz).
    core.ecs.set(ogre, "yaw", math.atan2(-(px - x), -(pz - z)))
end

local function remove()
    if ogre ~= 0 then core.ecs.kill(ogre) end
    ogre = 0
end

local function spawn(player: number)
    local px, py, pz = core.player_pos(player)
    if px == nil then return end
    local lx, _, lz = core.player_look(player)
    lx, lz = lx or 0, lz or -1
    local n = math.sqrt(lx * lx + lz * lz)
    if n < .01 then lx, lz, n = 0, -1, 1 end
    local x, z = px + lx / n * 14, pz + lz / n * 14      -- 14 nodes ahead: he is 10 tall and 6 wide
    remove()
    ogre = core.ecs.spawn(KIND, x, py, z) or 0
    if ogre == 0 then
        core.chat(player, "L'orco non si e' fatto vedere.")
        return
    end
    core.ecs.visible(ogre, true)
    core.ecs.model(ogre, MODEL)
    core.ecs.box(ogre, 3.0, 10.0)
    face(x, z, px :: number, pz)
    step, left = 1, 0.0
end

core.event.on("core:command", function(ev)
    if ev.name ~= "orco" then return end
    local what = string.lower(string.match(ev.args or "", "%S+") or "")
    if what == "via" then
        remove()
        core.chat(ev.player, "L'orco se ne va ballando.")
        return
    end
    if ogre == 0 or what == "" then spawn(ev.player) end
    if ogre == 0 then return end
    if CLIPS[what] then
        fixed = what
        play(what)
        core.chat(ev.player, `L'orco balla: {what}.`)
    else
        fixed = nil
        step, left = 1, 0.0
        core.chat(ev.player, "L'orco balla il suo giro: tarantella, inchino, valzer, inchino.")
    end
end)

core.event.on("core:tick", function(ev)
    if ogre == 0 or fixed then return end
    left -= ev.dt
    if left <= 0 then
        local r = ROUND[step]
        play(r.clip)
        left = r.secs
        step = step % #ROUND + 1
    end
end)
