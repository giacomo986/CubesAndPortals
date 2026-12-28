--!strict
-- The toll: how well each player is fighting, as in the games where a fight is
-- a performance. A blow is worth more with a weapon other than the last ones,
-- a kill more than a blow; being struck costs a good part of it and standing
-- about lets it run out. Seven degrees, from Dolente to Santo Macabro: at each
-- one gained a bell tolls. hud.luau shows it.
--
-- Beside it, the scythe's hunger: what is killed fills it, and full, the next
-- blow lets it out all round the player.
--
-- And the lumini, small lights the dead leave: what the gravedigger is paid in.
local S = {}

local AT = { 1, 20, 40, 60, 80, 100, 120 }   -- the points each degree begins at
local TOP = 135
local HOLD, FALL = 2.5, 5.0                  -- seconds before it runs out, and points a second after
S.C = 2
local clock = 0.0

type State = { points: number, rank: number, quiet: number, last: { string }, hunger: number, lumi: number, sent: string, swung: number }
local all: { [number]: State } = {}
S.spared = {} :: { [number]: boolean }       -- creatures that are nobody's enemy: a blow at them is worth nothing

local function key(p: number): string
    local k = string.gsub(core.player_key(p), ":", "")
    return "lumi:" .. string.sub(if k ~= "" then k else core.player_name(p), 1, 48)
end

local function of(p: number): State
    local s = all[p]
    if s == nil then
        s = { points = 0, rank = 0, quiet = 0, last = {}, hunger = 0, lumi = tonumber(core.storage_get(key(p))) or 0, sent = "", swung = -1 }
        all[p] = s
    end
    return s
end

local function rank_of(points: number): number
    local r = 0
    for i, at in AT do if points >= at then r = i end end
    return r
end

function S.rank(p: number): number return of(p).rank end
function S.lumi(p: number): number return of(p).lumi end
function S.pay(p: number, n: number): boolean
    local s = of(p)
    if s.lumi + n < 0 then return false end
    s.lumi += n
    core.storage_set(key(p), tostring(s.lumi))
    return true
end

local function gain(p: number, n: number)
    local s = of(p)
    s.points = math.min(TOP, s.points + n)
    s.quiet = 0
    local r = rank_of(s.points)
    if r > s.rank then
        local x, y, z = core.player_pos(p)
        if x and r >= S.C then core.play_sound("cimitero:rintocco", x, y + 6, z) end
    end
    s.rank = r
end

function S.struck(p: number)
    local s = of(p)
    s.points *= 0.55
    s.rank = rank_of(s.points)
end

local WORTH: { [string]: number } = {
    ["cimitero:scudiero"] = 3, ["cimitero:spettro"] = 3, ["cimitero:gargoyle"] = 5, ["cimitero:sposa_pietra"] = 8,
}

-- A blow landed: `what` it was dealt with, a move's name or the thing in the hand.
function S.hit(p: number, what: string, target: number, killed: boolean)
    if S.spared[target] then return end
    local s = of(p)
    -- One swing through many counts once, and a little for each of the others.
    local same = clock - s.swung < 0.06
    s.swung = clock
    if same then gain(p, 1) end
    local again = 0
    for _, h in s.last do if h == what then again += 1 end end
    if not same then
        table.insert(s.last, 1, what)
        s.last[6] = nil
        gain(p, math.max(0.3, (if what == "lumi" then 0.8 else 5) * (1 - again * 0.19)))
    end
    if s.hunger >= 100 and what ~= "lumi" then
        s.hunger = 0
        local x, y, z = core.player_pos(p)
        if x then
            core.blast(x, y + 1, z, 6.5, 12)
            core.heal(p, 4)
            core.play_sound("cimitero:falce", x, y + 1, z)
            core.net.send(0, string.format("falce\t%.2f\t%.2f\t%.2f", x, y + 1, z))
        end
    end
    if killed then
        gain(p, 4)
        s.hunger = math.min(100, s.hunger + 14)
        core.heal(p, 2)                          -- what held it up goes to whoever put it down
        S.pay(p, WORTH[core.mob_kind(target)] or 1)
    end
end
S.gain = gain
-- Beckoning is worth something only with somebody there to see it, and not twice in a row.
local beckoned: { [number]: number } = {}
function S.taunt(p: number, seen: number)
    if seen == 0 or clock < (beckoned[p] or 0) then return end
    beckoned[p] = clock + 6
    gain(p, 10)
end
core.event.on("core:hit", function(ev)
    local p = ev.player :: number
    local held = core.held_item(p)
    -- Only what belongs to this world is worth anything.
    if string.sub(held, 1, 9) ~= "cimitero:" then return end
    S.hit(p, held, ev.target :: number, ev.killed == true)
end)
core.event.on("core:hurt", function(ev) S.struck(ev.player :: number) end)
core.event.on("core:died", function(ev)
    local s = of(ev.player :: number)
    s.points, s.rank, s.hunger = 0, 0, 0
end)

core.event.on("core:tick", function(ev)
    clock += ev.dt
    for _, p in core.players() do
        local s = of(p)
        s.quiet += ev.dt
        if s.quiet > HOLD and s.points > 0 then
            s.points = math.max(0, s.points - FALL * ev.dt)
            s.rank = rank_of(s.points)
        end
        local low = if s.rank == 0 then 0 else AT[s.rank]
        local high = AT[s.rank + 1] or TOP
        local line = `stile\t{s.rank}\t{(s.points - low) / (high - low) * 20 // 1}\t{s.hunger // 1}\t{s.lumi}`
        if line ~= s.sent then
            s.sent = line
            core.net.send(p, line)
        end
    end
    for p in all do if core.player_pos(p) == nil then all[p] = nil end end
end)

return S
