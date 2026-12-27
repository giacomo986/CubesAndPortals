--!strict
-- What the server says a place of every tick (twenty a second), drawn at every
-- picture in between: along the straight from one to the next, a tick and a
-- little behind, as the engine draws a creature (glide, client main.cpp).
-- Running after the last place said, faster far from it and slower near, went
-- by fits twenty times a second.
local M = {}
local TICK, BEHIND = 0.05, 0.06
type Said = { at: number, v: { number } }
export type Passo = { said: { Said } }

function M.new(): Passo return { said = {} } end
-- Said now; `turns`: which of them are angles, gone round by the short way.
function M.says(p: Passo, now: number, v: { number }, turns: { [number]: boolean }?)
    local last = p.said[#p.said]
    if last then
        if turns then for i in turns do v[i] = last.v[i] + (v[i] - last.v[i] + math.pi) % (2 * math.pi) - math.pi end end
        -- A tick after the one before, whenever it came; still a while, from now, and it stood there till then.
        local due = last.at + TICK
        if math.abs(now - due) > 0.12 then
            due = now
            p.said = { { at = now - TICK, v = last.v } }
        else due += (now - due) * 0.05 end
        table.insert(p.said, { at = due, v = v })
        if #p.said > 4 then table.remove(p.said, 1) end
    else p.said[1] = { at = now, v = v } end
end
-- There at once: it was put somewhere else.
function M.put(p: Passo, now: number, v: { number }) p.said = { { at = now, v = v } } end
function M.at(p: Passo, now: number): { number }
    local said, t = p.said, now - BEHIND
    local k = #said
    while k > 2 and said[k - 1].at > t do k -= 1 end
    local b, a = said[k], said[math.max(k - 1, 1)]
    -- Never past the newest: not every place said is followed by another.
    local q = if b.at > a.at then math.clamp((t - a.at) / (b.at - a.at), 0, 1) else 1
    local out = table.create(#b.v, 0.0)
    for i = 1, #b.v do out[i] = a.v[i] + (b.v[i] - a.v[i]) * q end
    return out
end
return M
