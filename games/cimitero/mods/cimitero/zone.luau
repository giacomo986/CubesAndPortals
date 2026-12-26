--!strict
-- Ground that is about to hurt: red for as long as `wait` says, then what was
-- announced comes up out of it and whoever still stands there takes it. Said
-- once to every player's machine, where rosso.luau draws it.
--   tonda      a circle of radius a
--   striscia   from x, z along fx, fz: a long, b wide
--   salvo      everywhere but a circle of radius a: b, how far everywhere goes
--   spicchi    four of the eight eighths of a circle of radius a; b 0 or 1: which four
-- A leap clears none of it, unless it is a high one: HIGH. No leap clears fire, nor what is everywhere.
-- Each of those who announce has zones of its own (`whose`): the bride "", the others by name.
local Z = {}
export type Zone = { kind: string, x: number, y: number, z: number, fx: number, fz: number, a: number, b: number, t: number, wait: number, hurts: number, style: string, whose: string }
local all: { Zone } = {}
local HIGH = 1.7
Z.reaches = function(_: number, _: number, _: number, _: number): boolean return false end :: (number, number, number, number) -> boolean

for _, m in { "tonda", "piena", "spicchio", "spicchio_pieno", "riga", "riga_piena", "fuori", "fuori_piena" } do core.register_model("cimitero:zona_" .. m, `zona_{m}.gltf`) end

-- `style`: what comes up: "rovi", "taglio", "petalo", "schianto", "cera", "fiamma"; "" when it is somebody's body that comes.
function Z.adds(kind: string, x: number, y: number, z: number, a: number, b: number, wait: number, hurts: number, style: string, fx: number?, fz: number?, whose: string?)
    local g: Zone = { kind = kind, x = x, y = y, z = z, fx = fx or 0, fz = fz or 1, a = a, b = b, t = 0, wait = wait, hurts = hurts, style = style, whose = whose or "" }
    table.insert(all, g)
    core.net.send(0, string.format("zona\t%s\t%s\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.3f\t%.3f\t%.2f", kind, style, x, y, z, a, b, g.fx, g.fz, wait))
end
function Z.holds(g: Zone, x: number, z: number): boolean
    local dx, dz = x - g.x, z - g.z
    if g.kind == "striscia" then
        local along = dx * g.fx + dz * g.fz
        return along > 0 and along < g.a and math.abs(dx * g.fz - dz * g.fx) < g.b / 2
    end
    if g.kind == "salvo" then return dx * dx + dz * dz > g.a * g.a and dx * dx + dz * dz < g.b * g.b end
    if dx * dx + dz * dz > g.a * g.a then return false end
    if g.kind == "tonda" then return true end
    return (math.atan2(dz, dx) + math.pi / 8) // (math.pi / 4) % 2 == g.b
end
-- What comes due now is given to `lands`, and to those of `who` who are in it.
function Z.step(dt: number, who: { number }, lands: (Zone) -> (), whose: string?)
    for i = #all, 1, -1 do
        local g = all[i]
        if g.whose ~= (whose or "") then continue end
        g.t += dt
        if g.t < g.wait then continue end
        table.remove(all, i)
        lands(g)
        if g.hurts <= 0 then continue end
        for _, p in who do
            local x, y, z = core.player_pos(p)
            if x == nil or y == nil or z == nil or y - g.y > (if g.style == "fiamma" then 9 else HIGH) or not Z.holds(g, x, z) then continue end
            local dx, dz = x - g.x, z - g.z
            if g.kind == "striscia" then
                local s = if dx * g.fz - dz * g.fx > 0 then 1 else -1
                dx, dz = g.fz * s, -g.fx * s
            end
            local l = math.max(math.sqrt(dx * dx + dz * dz), 0.05)
            Z.reaches(p, g.hurts, dx / l, dz / l)
        end
    end
end
-- How long until something lands on whoever stands there; nil: nothing will.
function Z.soon(x: number, z: number, whose: string?): number?
    local least: number? = nil
    for _, g in all do
        if g.whose == (whose or "") and Z.holds(g, x, z) and (least == nil or g.wait - g.t < least) then least = g.wait - g.t end
    end
    return least
end
function Z.clear(whose: string?)
    for i = #all, 1, -1 do
        if all[i].whose == (whose or "") then
            table.remove(all, i)
            core.net.send(0, "zona\tvia")
        end
    end
end
return Z
