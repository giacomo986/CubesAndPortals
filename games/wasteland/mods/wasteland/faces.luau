--!strict
-- What talk.luau asks of a face, for people whose face is painted on them:
-- nothing moves. The characters with faces of their own use the add-ons' one.
local F = {}
export type Face = { id: number }
function F.new(id: number): Face return { id = id } end
function F.feel(_: Face, _: string, _: number) end
function F.talk(_: Face, _: number) end
return F
