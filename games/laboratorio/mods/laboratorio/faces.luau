--!strict
-- What talk.luau asks of a face. Dado's is two lamps in a die and the tape has none: nothing to move.
local F = {}
export type Face = { id: number }
function F.new(id: number): Face return { id = id } end
function F.feel(_: Face, _: string, _: number) end
function F.talk(_: Face, _: number) end
return F
