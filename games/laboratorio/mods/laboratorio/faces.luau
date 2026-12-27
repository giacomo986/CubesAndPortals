--!strict
-- The faces of Pepe and Bruno (miccia.luau): their bodies have no eyes and no
-- mouth, and wear a look for each (core.mob_wear), changed from here. The
-- add-ons' faces.luau, less what blows do to them. Whoever was never set up
-- has a face that does not move: Dado's is two lamps in a die.
local ON_EYES, ON_MOUTH = 1, 2             -- core.mob_wear's slots
local SHUT = 3                             -- ticks (20 a second) a blink lasts
local BLINK_FROM, BLINK_TO = 40, 110       -- between one and the next
local LOOKS = { "plain", "happy", "angry", "scared", "sad" }

export type Face = { id: number, who: string, look: string, till: number, talks: number, blink: number, eyes: string, mouth: string }
local F = {}
local WHO: { [string]: { eyes: { [string]: number }, mouths: { [string]: number } } } = {}
local now = 0

function F.setup(who: string)
    local eyes: { [string]: number }, mouths: { [string]: number } = {}, {}
    WHO[who] = { eyes = eyes, mouths = mouths }
    for _, l in { "plain", "happy", "angry", "scared", "sad", "shut", "left", "right" } do
        eyes[l] = core.register_model(`laboratorio:{who}_eyes_{l}`, `{who}_eyes_{l}.gltf`)
    end
    for _, l in { "plain", "happy", "angry", "scared", "sad", "open" } do
        mouths[l] = core.register_model(`laboratorio:{who}_mouth_{l}`, `{who}_mouth_{l}.gltf`)
    end
end
function F.feel(f: Face, look: string, ticks: number)
    f.look = if table.find(LOOKS, look) then look else "plain"
    f.till = if ticks > 0 then now + ticks else 0
end
function F.talk(f: Face, ticks: number) f.talks = now + ticks end
-- Only what changed is put on.
local function show(f: Face)
    local w = WHO[f.who]
    if w == nil then return end
    if f.till > 0 and now >= f.till then F.feel(f, "plain", 0) end
    if now >= f.blink + SHUT then f.blink = now + math.random(BLINK_FROM, BLINK_TO) end
    local eyes, mouth = f.look, f.look
    local at = now + f.id * 37             -- not all of them at once
    if eyes == "plain" and at % 240 < 26 then eyes = if at % 480 < 240 then "left" else "right" end
    if now >= f.blink and eyes ~= "scared" then eyes = "shut" end
    if now < f.talks and now // 3 % 2 == 0 then mouth = "open" end
    if eyes ~= f.eyes then
        f.eyes = eyes
        core.mob_wear(f.id, ON_EYES, w.eyes[eyes])
    end
    if mouth ~= f.mouth then
        f.mouth = mouth
        core.mob_wear(f.id, ON_MOUTH, w.mouths[mouth])
    end
end
-- For one just made: it is never seen without a face.
function F.new(id: number, who: string?): Face
    local f: Face = { id = id, who = who or "", look = "plain", till = 0, talks = 0, blink = now + BLINK_FROM, eyes = "", mouth = "" }
    show(f)
    return f
end
-- Every tick, with all the faces there are.
function F.tick(faces: { Face })
    now += 1
    for _, f in faces do show(f) end
end
return F
