--!strict
-- Faces that change, for the characters of the story met in this world: their
-- bodies have none and wear a look for the eyes and one for the mouth
-- (<who>_eyes_<look>.gltf, <who>_mouth_<look>.gltf, brought here by
-- tools/make_sposi_boss.py). By itself a face blinks and looks aside. What the
-- add-ons' faces.luau does, by the creature's id, so that faces.luau can ask
-- it for whoever talks.
local ON_EYES, ON_MOUTH = 1, 2             -- core.mob_wear's slots
local LOOKS = { "plain", "happy", "angry", "scared", "sad", "mad" }
type Looks = { eyes: { [string]: number }, mouths: { [string]: number } }
type Face = { who: string, look: string, talks: number, blink: number, eyes: string, mouth: string }
local WHO: { [string]: Looks } = {}
local all: { [number]: Face } = {}
local now = 0
local V = {}

-- Once, as the mod loads. `mad`: this one has that look too.
function V.setup(who: string, mad: boolean?)
    local l: Looks = { eyes = {}, mouths = {} }
    WHO[who] = l
    for _, look in { "plain", "happy", "angry", "scared", "sad", "shut", "left", "right" } do
        l.eyes[look] = core.register_model(`wasteland:{who}_eyes_{look}`, `{who}_eyes_{look}.gltf`)
    end
    for _, look in { "plain", "happy", "angry", "scared", "sad", "open" } do
        l.mouths[look] = core.register_model(`wasteland:{who}_mouth_{look}`, `{who}_mouth_{look}.gltf`)
    end
    if mad then
        l.eyes.mad = core.register_model(`wasteland:{who}_eyes_mad`, `{who}_eyes_mad.gltf`)
        l.mouths.mad = core.register_model(`wasteland:{who}_mouth_mad`, `{who}_mouth_mad.gltf`)
    end
end

local function show(id: number, f: Face)
    if now >= f.blink + 3 then f.blink = now + math.random(40, 110) end
    local eyes, mouth = f.look, f.look
    local at = now + id * 37
    if eyes == "plain" and at % 240 < 26 then eyes = if at % 480 < 240 then "left" else "right" end
    if now >= f.blink and eyes ~= "scared" and eyes ~= "mad" then eyes = "shut" end
    if now < f.talks and now // 3 % 2 == 0 then mouth = "open" end
    if eyes ~= f.eyes then
        f.eyes = eyes
        core.mob_wear(id, ON_EYES, WHO[f.who].eyes[eyes])
    end
    if mouth ~= f.mouth then
        f.mouth = mouth
        core.mob_wear(id, ON_MOUTH, WHO[f.who].mouths[mouth])
    end
end

-- For one just made, or made another kind: it is never seen without a face.
function V.new(id: number, who: string, look: string)
    local f: Face = { who = who, look = look, talks = 0, blink = now + 40, eyes = "", mouth = "" }
    all[id] = f
    show(id, f)
end
function V.feel(id: number, look: string)
    local f = all[id]
    if f and table.find(LOOKS, look) then f.look = look end
end
function V.talk(id: number, ticks: number)
    local f = all[id]
    if f then f.talks = now + ticks end
end
function V.tick()
    now += 1
    for id, f in all do if core.mob_pos(id) == nil then all[id] = nil else show(id, f) end end
end

return V
