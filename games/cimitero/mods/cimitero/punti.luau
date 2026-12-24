--!strict
-- What is struck to get at something else: the seals on the way to the
-- cathedral, and in it whatever the Celebrante draws on (celebrante.luau) --
-- the desks his vow is read from, the anchors of the great bell, the hearts
-- that feed his sun. No creatures: they stand where they were put, and break.
-- gloria.luau draws them, with a thread of light to whomever they serve.
local K = require("./compagnia")
local P = {}
export type Point = { key: string, kind: string, x: number, y: number, z: number, life: number, full: number, r: number, to: number, shut: boolean, breaks: (number) -> () }
local all: { [string]: Point } = {}
local T = K.new()

for _, k in { "leggio", "ancora", "cuore", "sigillo" } do K.model(k) end

local function tells(p: Point)
    core.net.send(0, string.format("gloria\tpunto\t%s\t%s\t%.2f\t%.2f\t%.2f\t%.2f\t%d\t%d", p.key, p.kind, p.x, p.y, p.z, p.life / p.full, p.to, if p.shut then 1 else 0))
end
-- `to`: the creature it serves. `shut`: there, and not to be broken yet.
function P.adds(key: string, kind: string, x: number, y: number, z: number, life: number, r: number, breaks: (number) -> (), to: number?, shut: boolean?)
    local p: Point = { key = key, kind = kind, x = x, y = y, z = z, life = life, full = life, r = r, to = to or 0, shut = shut == true, breaks = breaks }
    all[key] = p
    tells(p)
end
function P.opens(key: string)
    local p = all[key]
    if p and p.shut then
        p.shut = false
        tells(p)
    end
end
function P.has(key: string): boolean return all[key] ~= nil end
function P.list(stem: string): { Point }
    local list = {}
    for key, p in all do if string.sub(key, 1, #stem) == stem then table.insert(list, p) end end
    return list
end
-- How much there is left of all of them together, of so many: 0 to 1.
function P.left(stem: string, of: number): number
    local sum = 0.0
    for _, p in P.list(stem) do sum += p.life / p.full end
    return sum / math.max(of, 1)
end
function P.drop(key: string)
    if all[key] == nil then return end
    all[key] = nil
    core.net.send(0, `gloria\tvia\t{key}`)
end
function P.clear(stem: string) for _, p in P.list(stem) do P.drop(p.key) end end
function P.hurts(p: Point, worth: number, by: number)
    if p.shut or all[p.key] ~= p then return end
    p.life -= worth
    if p.life > 0 then
        tells(p)
        K.sound("punto_colpo", p.x, p.y, p.z)
        return
    end
    all[p.key] = nil
    core.net.send(0, `gloria\trotto\t{p.key}`)
    K.sound("punto_rotto", p.x, p.y, p.z)
    if by ~= 0 then
        K.stile.gain(by, 14)
        K.stile.pay(by, 1)
    end
    p.breaks(by)
end
T.slashed = function(by: number, x: number, y: number, z: number, m: any, fx: number, fz: number): boolean
    local any = false
    for _, p in table.clone(all) do
        local dx, dz = p.x - x, p.z - z
        local far = math.max(math.sqrt(dx * dx + dz * dz), 0.05)
        if far > m.reach + p.r or math.abs(p.y + 0.6 - y) > 3.4 or far > p.r + 0.5 and (dx * fx + dz * fz) / far < math.min(m.wide, 0.5) then continue end
        any = true
        core.net.send(0, string.format("urto\t%.2f\t%.2f\t%.2f\t%d", p.x - dx / far * p.r * 0.7, y + 1.1, p.z - dz / far * p.r * 0.7, if p.shut then 1 else 0))
        if p.shut then
            K.sound("parata", p.x, y, p.z)
            K.teaches(by, "sigillo", "Il sigillo non cede finché qualcuno, qui, gli fa la guardia.")
        else
            P.hurts(p, m.damage, by)
        end
    end
    return any
end
-- From elsewhere, for trying it: one of those that may be broken takes that much.
core.event.define("cimitero:punto", { fields = { player = "number", worth = "number" } })
core.event.on("cimitero:punto", function(ev)
    for _, p in all do
        if not p.shut then return P.hurts(p, ev.worth :: number, ev.player :: number) end
    end
end)
local since = 0.0
T.step = function(dt: number)
    since += dt
    if since < 1.5 then return end                    -- for whoever has come in since
    since = 0
    for _, p in all do tells(p) end
end
return P
