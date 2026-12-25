--!strict
-- What talk.luau asks of a face. Vela's change (volti.luau).
local V = require("./volti")
local F = {}
export type Face = { id: number }
function F.new(id: number): Face return { id = id } end
function F.feel(f: Face, look: string, _: number) V.feel(f.id, look) end
function F.talk(f: Face, ticks: number) V.talk(f.id, ticks) end
return F
