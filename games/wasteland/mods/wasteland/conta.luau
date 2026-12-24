--!strict
-- How many enemies there are: so many and no more. Each meeting along the way
-- is written down where it happens (A.meets), whoever is brought down is
-- remembered with the world and never comes again, and a place that has nobody
-- left stays quiet. Somebody left behind alive comes back when they do.
--
-- A meeting is made of units: one enemy, or a company that comes whole. A
-- company of which even one has fallen does not come again.
local A = {}

export type Unit = { what: string, key: string, done: boolean, ids: { number } }
export type Meeting = { at: number, units: { Unit } }
local places: { [string]: { Meeting } } = {}
local owner: { [number]: Unit } = {}
local taking: Unit? = nil

-- What is met there, in order: how far along the way each waits, and who they are.
function A.meets(place: string, list: { { any } })
    local all: { Meeting } = {}
    for i, l in list do
        local m: Meeting = { at = l[1], units = {} }
        for k = 2, #l do
            local key = `conta:{place}:{i}:{k - 1}`
            table.insert(m.units, { what = l[k], key = key, done = core.storage_get(key) == "1", ids = {} })
        end
        table.insert(all, m)
    end
    places[place] = all
end

-- The first there with somebody to come, for who has got as far as `at`.
function A.next(place: string, at: number): Meeting?
    for _, m in places[place] do
        if m.at > at then continue end
        for _, u in m.units do if not u.done and #u.ids == 0 then return m end end
    end
    return nil
end

-- Those of a meeting that are still to be beaten: fn(who) makes them, and says whether it could.
function A.brings(m: Meeting, fn: (string) -> boolean): boolean
    local any = false
    for _, u in m.units do
        if u.done or #u.ids > 0 then continue end
        taking = u
        any = fn(u.what) or any
        taking = nil
    end
    return any
end
local function forgets(id: number, u: Unit)
    owner[id] = nil
    local i = table.find(u.ids, id)
    if i then table.remove(u.ids, i) end
end
-- Beaten without dying: tied, or run away for good.
function A.beaten(id: number)
    local u = owner[id]
    if u == nil or u.done then return end
    u.done = true
    core.storage_set(u.key, "1")
end
-- Called by whatever makes a body: whose it is, if it is one of these.
function A.born(id: number)
    if id == 0 then return end
    -- A number is given again once it is free: whoever had it is dead.
    local was = owner[id]
    if was then
        A.beaten(id)
        forgets(id, was)
    end
    local u = taking
    if u == nil then return end
    table.insert(u.ids, id)
    owner[id] = u
end

-- About to be taken out of the world, nobody being near.
function A.left(id: number)
    local u = owner[id]
    if u == nil then return end
    if core.mob_life(id) == nil then A.beaten(id) end
    forgets(id, u)
end

-- Whether everybody there has been beaten.
function A.over(place: string): boolean
    for _, m in places[place] do
        for _, u in m.units do if not u.done then return false end end
    end
    return true
end
-- How many are still to be beaten: a company counts as one.
function A.remain(): number
    local n = 0
    for _, all in places do
        for _, m in all do
            for _, u in m.units do if not u.done then n += 1 end end
        end
    end
    return n
end
-- Those of one place, all to be beaten or all beaten already: for trying what is past them.
function A.again_there(place: string, done: boolean)
    for _, m in places[place] do
        for _, u in m.units do
            u.done = done
            core.storage_set(u.key, if done then "1" else "")
        end
    end
end
-- All of them again, for trying it.
function A.again()
    for _, all in places do
        for _, m in all do
            for _, u in m.units do
                u.done = false
                core.storage_set(u.key, "")
            end
        end
    end
end

core.event.on("core:tick", function()
    for id, u in owner do
        if core.mob_life(id) == nil then
            A.beaten(id)
            forgets(id, u)
        end
    end
end)

return A
