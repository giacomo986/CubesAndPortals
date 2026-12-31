--!strict
-- arpg_game: point and click in the manner of isometric action RPGs. The camera looks down
-- from one fixed side (core.iso_view); the left button walks to where it is
-- pressed, strikes a creature, talks to a merchant, picks up what lies on the
-- ground; the right button uses the skill 1-4 chose.
--
-- The world is a town and three zones, laid out below (LAYOUT): areas joined by
-- corridors cut through high ground, nothing beyond them. Each area has its
-- level, and its creatures -- packs, champions, a named one now and then, a
-- lord at the end of a zone -- stand where the layout put them, wake when
-- somebody comes near and stay dead once killed, until the world is empty
-- again. The first area of each zone, the town and the crypt's door have a
-- waypoint; a scroll opens a town portal and the way back.
--
-- A character is a class (warrior, sorcerer, hunter), chosen on arrival, with
-- four skills, five points of strength, dexterity, vitality and energy and one
-- skill point a level. What they carry are items of many bases and five
-- rarities -- normal, magic, rare, unique and set -- with affixes rolled by the
-- level they dropped at; the town's smith, jeweller and alchemist buy and sell.
--
-- The SERVER decides every blow, every drop and every price. The half on the
-- player's machine sends what was clicked as the ray under the cursor; which
-- creature or thing that ray meets, how far the player is and whether the
-- mana is there are the server's own. It walks its body itself (core.walk), as
-- a player at the keys would, and the server's movement checks hold it to that.
--
-- `side = both`: the server runs the first half, a player's machine the
-- second, and a process that is its own server runs both and calls across.

local GROUND = 20     -- the floor's top block is one below this
local CHEST  = 1.0    -- where on a body a blow or a spell is aimed from and at

-- The walls between the camera and the player are thinned to a screen
-- (core.view_cut, set each frame by the client): inside the cone from the eye
-- to a node over the feet, CUT_R wide there, nearer the eye, more than a node
-- above the feet. A click goes through what is thinned there, on both sides, so a
-- creature or the floor behind a high wall is what it lands on, not the wall's
-- top. The engine's rule (CNP_CUT_GLSL), to four fifths of the radius: past
-- that most of the wall is drawn and is a wall to click.
local CUT_R = 6
local function in_cut(x: number, y: number, z: number, eye: {number}, feet: {number}): boolean
    if y < feet[2] + 1 then
        return false
    end
    local dx, dy, dz = feet[1] - eye[1], feet[2] + 1 - eye[2], feet[3] - eye[3]
    local len = math.sqrt(dx * dx + dy * dy + dz * dz)
    dx, dy, dz = dx / len, dy / len, dz / len
    local rx, ry, rz = x - eye[1], y - eye[2], z - eye[3]
    local along = rx * dx + ry * dy + rz * dz
    if along <= 0 or along > len - 0.6 then
        return false
    end
    local ox, oy, oz = rx - dx * along, ry - dy * along, rz - dz * along
    return ox * ox + oy * oy + oz * oz < (CUT_R * 0.8 * along / len) ^ 2   -- a cone from the eye
end

-- How far along a ray from the eye the first block not thinned away is, or nil
-- within `max`: core.raycast, carried on out of each cell in_cut passes.
local function ray_past_cut(o: {number}, d: {number}, feet: {number}?, max: number): number?
    local t = 0
    for _ = 1, 64 do
        local cx, cy, cz, dist = core.raycast(o[1] + d[1] * t, o[2] + d[2] * t, o[3] + d[3] * t, d[1], d[2], d[3],
                                              max - t)
        if cx == nil or dist == nil then
            return nil
        end
        local at = t + dist
        if feet == nil or not in_cut(o[1] + d[1] * at, o[2] + d[2] * at, o[3] + d[3] * at, o, feet) then
            return at
        end
        -- Out of that cell, along the ray, and on.
        local exit = math.huge
        for k, c in { cx, cy :: number, cz :: number } do
            if d[k] > 1e-6 then
                exit = math.min(exit, (c + 1 - o[k]) / d[k])
            elseif d[k] < -1e-6 then
                exit = math.min(exit, (c - o[k]) / d[k])
            end
        end
        t = math.max(exit, at) + 0.001
        if t >= max then
            return nil
        end
    end
    return nil
end

local side    = core.side()
local serving = side ~= "client"
local drawing = side ~= "server"

local clock = 0

-- Filled in below by whichever halves this process runs.
local heard = function(_text: string) end
local asked = function(_player: number, _text: string) end

local function tell(player: number, text: string)
    if drawing then
        heard(text)
    else
        core.net.send(player, text)
    end
end

local function words(text: string): {string}
    return string.split(text, " ")
end

-- A number from 0 to 1 for a cell or a region, the same every time for the same
-- one: what is where is a matter of the place, not of when it was made.
local function hash(x: number, z: number, salt: number): number
    local h = bit32.bxor(bit32.band(x * 73856093, 0xffffffff), bit32.band(z * 19349663, 0xffffffff),
                         bit32.band(salt * 83492791, 0xffffffff))
    h = bit32.band(h * 2654435761, 0xffffffff)
    return bit32.rshift(h, 8) / 16777216
end

-- ====================================================================== data
-- Shared by both halves: the server rolls and keeps items, a player's machine
-- reads the same codes to draw and describe them.

local D = {}

type Item = { b: number, r: number, l: number, x: number, a: { { number } } }
type Base = { name: string, cat: string, lvl: number, min: number, max: number?, def: number, spd: number,
              cls: number?, imp: { [string]: number }? }
type Affix = { pre: boolean, name: string, stat: string, lvl: number, min: number, max: number, g: string,
               only: string? }
type Special = { name: string, base: string, lvl: number?, s: { [string]: number } }
type SetDef = { name: string, items: { Special }, two: { [string]: number }, three: { [string]: number } }
type MobDef = { hp: number, xp: number, names: { string }?, boss: string?, prop: boolean?, arena: boolean? }
type PState = { name: string, cls: number, lvl: number, xp: number, gold: number, lpot: number, mpot: number,
                tp: number, str: number, dex: number, vit: number, ene: number, sp: number, kp: number,
                ranks: { number }, inv: { [number]: Item }, eq: { [number]: Item }, stash: { [number]: Item },
                wps: number, mana: number, next_blow: number, way_at: number, way_to: { number },
                st: { [string]: any }, lreg_acc: number, ls_acc: number, ms_acc: number, evade_until: number,
                tp_cool: number, restock: boolean, stock: { [string]: { { code: string, price: number } } },
                zone: number, dirty: boolean, factors: string, target: number?, pending: number?, goal: any,
                shop: string?, stash_open: boolean?, at_wp: number?, clip_until: number?, last_hit: number?,
                mats: { number }, idols: { number }, q: { [string]: { number } }, sold: { { code: string, price: number } },
                full_said: number?, slow_until: number?, helper: Helper,
                leap: { at: number, hit: number }? }   -- in the air: when it lands, the blow it brings
-- The warrior's hireling: hired at the gate warden, dressed in what is handed
-- to it, fighting by its weapon; raised again there, dearly, once fallen.
type Helper = { hired: boolean, alive: boolean, life: number, eq: { [number]: Item }, id: number, name: string,
                next_blow: number, sip_at: number, act_until: number, walk_at: number, hits: { [number]: number },
                dead_at: number, st: { [string]: any } }
type MobInfo = { kind: string, lvl: number, rank: number, real: number, taken: number, name: string }
type Proj = { id: number, kind: string, owner: number, x: number, y: number, z: number, vx: number, vz: number,
              t: number, life: number, dmg: number, hit: { [number]: boolean }, pierce: any, burst: any }
type EncState = { woke: boolean, ids: { [number]: { m: { any }, x: number, z: number } }, left: { { any } },
                  done: boolean }
type PropSt = { id: number?, broken: boolean? }
type Region = { x0: number, x1: number, y0: number, y1: number, act: () -> (), tip: any, cls: number? }
type Npc = { kind: string, name: string, x: number, z: number }

D.REACH      = 2.4     -- a blow lands from this far, feet to feet, across
D.BOW_RANGE  = 13      -- a bow's arrow is loosed from this far
D.BELT       = 8       -- potions of each kind, and scrolls, a player carries
D.BAG        = 40      -- the bag's squares, 10 by 4, one item each
D.STASH      = 40
D.MAX_LEVEL  = 40
D.MAX_RANK   = 20

-- Equipped, by square: the paper doll's ten.
D.EQ = { "weapon", "off", "head", "body", "hands", "feet", "waist", "neck", "ring", "ring" }
D.EQ_NAME = { "WEAPON", "OFF HAND", "HEAD", "BODY", "HANDS", "FEET", "WAIST", "NECK", "RING", "RING" }

-- name, colour; by rarity 0..4
D.RARITY = {
    [0] = { "NORMAL", 225, 225, 225 },
    [1] = { "MAGIC", 120, 140, 255 },
    [2] = { "RARE", 255, 225, 80 },
    [3] = { "UNIQUE", 205, 160, 90 },
    [4] = { "SET", 70, 225, 70 },
} :: { [number]: { any } }

-- What each kind of base is: where it is worn, which affixes it takes (W
-- weapons, A armour, J jewels and orbs), the letters on its square.
D.CAT = {
    sword  = { slot = "weapon", g = "W", icon = "SW" },
    axe    = { slot = "weapon", g = "W", icon = "AX" },
    mace   = { slot = "weapon", g = "W", icon = "MC" },
    dagger = { slot = "weapon", g = "W", icon = "DG" },
    bow    = { slot = "weapon", g = "W", icon = "BW", bow = true },
    staff  = { slot = "weapon", g = "W", icon = "ST" },
    wand   = { slot = "weapon", g = "W", icon = "WD" },
    shield = { slot = "off", g = "A", icon = "SH" },
    orb    = { slot = "off", g = "J", icon = "OB" },
    helm   = { slot = "head", g = "A", icon = "HM" },
    armor  = { slot = "body", g = "A", icon = "AR" },
    gloves = { slot = "hands", g = "A", icon = "GL" },
    boots  = { slot = "feet", g = "A", icon = "BT" },
    belt   = { slot = "waist", g = "A", icon = "BL" },
    ring   = { slot = "ring", g = "J", icon = "RG" },
    amulet = { slot = "neck", g = "J", icon = "AM" },
} :: { [string]: { slot: string, g: string, icon: string, bow: boolean? } }

-- The bases: name, kind, level, damage (weapons) or defence, speed (seconds a
-- blow takes, against 1), the class it is for if only one, what it always has.
-- Appended only: an item is saved by its base's place in this list.
local function base(name: string, cat: string, lvl: number, a: number, b: number?, spd: number?, cls: number?,
                    imp: { [string]: number }?): Base
    return { name = name, cat = cat, lvl = lvl, min = a, max = b, def = if b == nil then a else 0,
             spd = spd or 1, cls = cls, imp = imp }
end
D.BASES = {
    base("SHORT SWORD", "sword", 1, 2, 6),
    base("LONG SWORD", "sword", 6, 4, 11),
    base("BROAD SWORD", "sword", 12, 7, 17),
    base("WAR SWORD", "sword", 18, 11, 25),
    base("HAND AXE", "axe", 1, 3, 5, 1.1),
    base("BATTLE AXE", "axe", 8, 6, 15, 1.1),
    base("GREAT AXE", "axe", 16, 12, 28, 1.15),
    base("CLUB", "mace", 1, 2, 7, 1.1),
    base("WAR HAMMER", "mace", 10, 7, 18, 1.15),
    base("DAGGER", "dagger", 1, 1, 5, 0.8),
    base("KRIS", "dagger", 10, 4, 10, 0.8),
    base("SHORT BOW", "bow", 1, 2, 5),
    base("LONG BOW", "bow", 7, 3, 10),
    base("WAR BOW", "bow", 15, 6, 17),
    base("HUNTER'S BOW", "bow", 10, 5, 12, 0.9, 3, { ias = 10 }),
    base("STAFF", "staff", 1, 2, 6, 1.2, nil, { mana = 10 }),
    base("BATTLE STAFF", "staff", 12, 6, 14, 1.2, nil, { mana = 25 }),
    base("WAND", "wand", 3, 1, 4, 1, 2, { mana = 15 }),
    base("BONE WAND", "wand", 14, 3, 7, 1, 2, { sk = 1 }),
    base("BUCKLER", "shield", 1, 4),
    base("KITE SHIELD", "shield", 7, 10),
    base("TOWER SHIELD", "shield", 14, 20, nil, 1, 1, { dr = 3 }),
    base("ORB", "orb", 3, 0, nil, 1, 2, { mana = 20 }),
    base("EYE ORB", "orb", 14, 0, nil, 1, 2, { mana = 35, mreg = 20 }),
    base("CAP", "helm", 1, 3),
    base("HELM", "helm", 6, 7),
    base("GREAT HELM", "helm", 14, 14, nil, 1, 1, { life = 10 }),
    base("HOOD", "helm", 8, 5, nil, 1, 3, { dex = 5 }),
    base("QUILTED ARMOR", "armor", 1, 8),
    base("LEATHER ARMOR", "armor", 4, 14),
    base("CHAIN MAIL", "armor", 9, 24),
    base("PLATE MAIL", "armor", 16, 40),
    base("LEATHER GLOVES", "gloves", 1, 2),
    base("CHAIN GLOVES", "gloves", 8, 4),
    base("GAUNTLETS", "gloves", 15, 7),
    base("BOOTS", "boots", 1, 2),
    base("CHAIN BOOTS", "boots", 8, 4),
    base("GREAVES", "boots", 15, 7),
    base("SASH", "belt", 1, 2),
    base("BELT", "belt", 8, 4),
    base("HEAVY BELT", "belt", 15, 7),
    base("RING", "ring", 1, 0),
    base("AMULET", "amulet", 1, 0),
} :: { Base }
D.BASE_OF = {} :: { [string]: number }
for i, b in D.BASES do
    D.BASE_OF[b.name] = i
end

-- What an equipped item is drawn as on the body, for everybody (core.player_wear,
-- slot k of the paper doll): arpg_core's "gear_<its base>", nothing for a ring;
-- its trim gold on a unique and green on a set (dyes 5 and 6).
D.GEAR_DYE = { [3] = 5, [4] = 6 } :: { [number]: number }
function D.wear(p: number, k: number, it: Item?)
    local model = 0
    if it and D.BASES[it.b] then
        local file = (string.gsub(string.gsub(string.lower(D.BASES[it.b].name), "'", ""), " ", "_"))
        model = core.model_id("arpg_core:gear_" .. file)
    end
    core.player_wear(p, k, model, if model ~= 0 then D.GEAR_DYE[(it :: Item).r] or 0 else 0)
end

-- The clip a body plays for a blow, a shot or a spell (core.player_clip, the
-- robot's), and how long it lasts.
D.CLIP = { sword_slash = 0.8, sword_overhead = 0.87, dagger_stab = 0.42, spin_slash = 0.54, war_cry = 0.83,
           jump = 0.6, bow_shoot = 0.71, staff_cast = 0.54, cast_nova = 0.67, leap = 1.0, leap_slam = 0.5 }
           :: { [string]: number }

-- How a stat reads on an item, and on the character sheet.
D.STAT = {
    ed = "+%d%% ENHANCED DAMAGE", maxd = "+%d TO MAXIMUM DAMAGE", edef = "+%d%% ENHANCED DEFENSE",
    def = "+%d DEFENSE", life = "+%d TO LIFE", mana = "+%d TO MANA", str = "+%d TO STRENGTH",
    dex = "+%d TO DEXTERITY", vit = "+%d TO VITALITY", ene = "+%d TO ENERGY",
    ias = "+%d%% ATTACK SPEED", frw = "+%d%% FASTER RUN", ls = "%d%% LIFE STOLEN PER HIT",
    ms = "%d%% MANA STOLEN PER HIT", lreg = "REPLENISH %d LIFE A SECOND", mreg = "+%d%% MANA REGENERATION",
    mf = "+%d%% BETTER CHANCE OF MAGIC ITEMS", gf = "+%d%% EXTRA GOLD", dr = "DAMAGE REDUCED BY %d%%",
    sk = "+%d TO ALL SKILLS", fire = "ADDS %d FIRE DAMAGE", crit = "%d%% CHANCE OF DOUBLE DAMAGE",
} :: { [string]: string }
-- The order an item lists them in.
D.STAT_ORDER = { "sk", "ed", "maxd", "fire", "ias", "crit", "edef", "def", "life", "mana", "str", "dex", "vit",
                 "ene", "frw", "ls", "ms", "lreg", "mreg", "dr", "mf", "gf" }

-- The affixes: a prefix or not, its word, the stat, the level it first rolls
-- at, its range, the kinds it goes on (W A J), and a kind it is only for.
-- Appended only: an item is saved by an affix's place in this list.
local function affix(pre: boolean, name: string, stat: string, lvl: number, a: number, b: number, g: string,
                     only: string?): Affix
    return { pre = pre, name = name, stat = stat, lvl = lvl, min = a, max = b, g = g, only = only }
end
D.AFFIX = {
    affix(true, "SHARP", "ed", 1, 10, 20, "W"),
    affix(true, "FINE", "ed", 5, 21, 35, "W"),
    affix(true, "CRUEL", "ed", 12, 36, 60, "W"),
    affix(true, "MERCILESS", "ed", 18, 61, 90, "W"),
    affix(true, "JAGGED", "maxd", 1, 2, 4, "W"),
    affix(true, "VICIOUS", "maxd", 10, 5, 9, "W"),
    affix(true, "STURDY", "edef", 1, 10, 20, "A"),
    affix(true, "STRONG", "edef", 6, 21, 35, "A"),
    affix(true, "GLORIOUS", "edef", 12, 36, 60, "A"),
    affix(true, "BLESSED", "edef", 18, 61, 90, "A"),
    affix(true, "LIZARD'S", "mana", 1, 5, 10, "AJ"),
    affix(true, "SNAKE'S", "mana", 6, 11, 20, "AJ"),
    affix(true, "SERPENT'S", "mana", 12, 21, 35, "J"),
    affix(true, "BURNING", "fire", 4, 2, 6, "WJ"),
    affix(true, "BLAZING", "fire", 12, 7, 14, "W"),
    affix(true, "ARCANE", "sk", 10, 1, 1, "J"),
    affix(true, "ARCHON", "sk", 18, 2, 2, "J", "amulet"),
    affix(true, "FORTUNATE", "mf", 3, 5, 15, "AJ"),
    affix(true, "LUCKY", "mf", 12, 16, 30, "J"),
    affix(true, "WARDED", "dr", 8, 3, 6, "A"),
    affix(true, "BULWARK", "dr", 16, 7, 12, "A"),
    affix(true, "BLOODY", "ls", 5, 3, 5, "WJ"),
    affix(true, "VAMPIRIC", "ls", 14, 6, 9, "W"),
    affix(false, "OF STRENGTH", "str", 1, 2, 5, "WAJ"),
    affix(false, "OF MIGHT", "str", 8, 6, 10, "WAJ"),
    affix(false, "OF THE TITAN", "str", 16, 11, 18, "AJ"),
    affix(false, "OF DEXTERITY", "dex", 1, 2, 5, "WAJ"),
    affix(false, "OF SKILL", "dex", 8, 6, 10, "WAJ"),
    affix(false, "OF PRECISION", "dex", 16, 11, 18, "AJ"),
    affix(false, "OF VIGOR", "vit", 1, 2, 5, "AJ"),
    affix(false, "OF THE BEAR", "vit", 8, 6, 10, "AJ"),
    affix(false, "OF THE MAMMOTH", "vit", 16, 11, 18, "AJ"),
    affix(false, "OF ENERGY", "ene", 1, 2, 5, "WJ"),
    affix(false, "OF THE MIND", "ene", 8, 6, 10, "WJ"),
    affix(false, "OF WIZARDRY", "ene", 16, 11, 18, "J"),
    affix(false, "OF THE JACKAL", "life", 1, 5, 10, "AJ"),
    affix(false, "OF THE FOX", "life", 6, 11, 20, "AJ"),
    affix(false, "OF THE WOLF", "life", 12, 21, 35, "AJ"),
    affix(false, "OF THE TIGER", "life", 18, 36, 55, "A"),
    affix(false, "OF HASTE", "ias", 3, 10, 15, "WJ"),
    affix(false, "OF SWIFTNESS", "ias", 12, 16, 25, "W"),
    affix(false, "OF PACING", "frw", 1, 5, 10, "A", "boots"),
    affix(false, "OF RUNNING", "frw", 8, 11, 20, "A", "boots"),
    affix(false, "OF THE WIND", "frw", 15, 21, 30, "A", "boots"),
    affix(false, "OF REGENERATION", "lreg", 4, 1, 2, "AJ"),
    affix(false, "OF RENEWAL", "lreg", 14, 3, 5, "AJ"),
    affix(false, "OF THE SPRING", "mreg", 1, 10, 25, "J"),
    affix(false, "OF FOCUS", "mreg", 10, 26, 50, "J"),
    affix(false, "OF THE LEECH", "ms", 6, 2, 4, "WJ"),
    affix(false, "OF GREED", "gf", 1, 15, 40, "AJ"),
    affix(false, "OF RUIN", "crit", 8, 3, 6, "W"),
    affix(false, "OF SLAUGHTER", "crit", 16, 7, 12, "W"),
    affix(false, "OF WARDING", "def", 1, 3, 8, "A"),
} :: { Affix }

-- Two words a rare item is called by: x = first * 16 + second.
D.RARE_A = { "GRIM", "DOOM", "BLOOD", "BONE", "STORM", "SHADOW", "GHOUL", "RUNE", "WRAITH", "HATE", "PAIN",
             "DREAD", "GALE", "VIPER", "RAVEN", "ASH" }
D.RARE_B = { "BITE", "EDGE", "SONG", "MARK", "SHELL", "WARD", "GRASP", "STRIDE", "COIL", "EYE", "LOOP",
             "SPIRE", "BRAND", "FANG", "VEIL", "KNOT" }

-- The uniques: a name, its base, the level it drops from, what it has.
D.UNIQUE = {
    { name = "THE GRAVECUTTER", base = "LONG SWORD", lvl = 7, s = { ed = 120, ls = 6, str = 10 } },
    { name = "EMBERWAND", base = "WAND", lvl = 5, s = { sk = 2, fire = 6, mana = 30 } },
    { name = "WHISPERWIND", base = "LONG BOW", lvl = 8, s = { ed = 100, ias = 20, dex = 15 } },
    { name = "BONEHELM", base = "HELM", lvl = 6, s = { edef = 80, life = 30, dr = 8 } },
    { name = "ASHEN SHROUD", base = "LEATHER ARMOR", lvl = 5, s = { edef = 120, frw = 15, mana = 20 } },
    { name = "GRIP OF THE DEAD", base = "CHAIN GLOVES", lvl = 9, s = { ls = 5, ias = 15, edef = 60 } },
    { name = "WANDERER'S STRIDE", base = "BOOTS", lvl = 3, s = { frw = 30, dex = 8, edef = 50 } },
    { name = "CIRCLE OF EMBERS", base = "RING", lvl = 6, s = { fire = 8, mf = 20, mana = 15 } },
    { name = "EYE OF THE CRYPT", base = "AMULET", lvl = 10, s = { sk = 1, life = 20, mana = 20 } },
    { name = "WALL OF AGES", base = "TOWER SHIELD", lvl = 14, s = { edef = 100, dr = 15, vit = 10 } },
    { name = "THE BUTCHER'S BILL", base = "BATTLE AXE", lvl = 10, s = { ed = 150, crit = 10, life = 20 } },
    { name = "STARFALL", base = "BATTLE STAFF", lvl = 12, s = { sk = 2, ene = 20, mreg = 50 } },
} :: { Special }

-- The sets, one for each class: three pieces, and what two and three of them
-- give besides their own. x = set * 10 + piece.
D.SET = {
    { name = "IRONWARD", items = {
        { name = "IRONWARD VISAGE", base = "GREAT HELM", s = { edef = 60, life = 20 } },
        { name = "IRONWARD HAUBERK", base = "PLATE MAIL", s = { edef = 70, str = 10 } },
        { name = "IRONWARD BASTION", base = "TOWER SHIELD", s = { edef = 50, dr = 5 } } },
      two = { life = 40 }, three = { dr = 10, sk = 1 } },
    { name = "EMBER CIRCLE", items = {
        { name = "EMBER CIRCLE ROD", base = "BONE WAND", s = { fire = 6, mana = 25 } },
        { name = "EMBER CIRCLE ORB", base = "EYE ORB", s = { ene = 15, mreg = 30 } },
        { name = "EMBER CIRCLE TORC", base = "AMULET", s = { life = 25, mana = 25 } } },
      two = { mana = 50 }, three = { sk = 2, mreg = 50 } },
    { name = "STALKER'S GARB", items = {
        { name = "STALKER'S RECURVE", base = "LONG BOW", s = { ed = 70, dex = 10 } },
        { name = "STALKER'S HIDE", base = "LEATHER ARMOR", s = { edef = 80, life = 20 } },
        { name = "STALKER'S TREADS", base = "BOOTS", s = { frw = 20, dex = 8 } } },
      two = { frw = 15 }, three = { ed = 60, ias = 20 } },
} :: { SetDef }

-- The classes: what they start with, how life and mana grow, their skills.
D.CLASS = {
    { key = "warrior", name = "WARRIOR", str = 25, dex = 20, vit = 25, ene = 10,
      life = 30, lpl = 2, lpv = 1.4, mana = 8, mpl = 1, mpe = 1,
      gear = { "SHORT SWORD", "BUCKLER" },
      text = "STEEL AND STRENGTH. QUICK BLOWS THAT CUT THROUGH A CROWD.",
      skills = {
          { name = "BASH", lvl = 1, cost = 3, text = "A BLOW FOR 150% OF WEAPON DAMAGE, +15% A RANK" },
          { name = "CLEAVE", lvl = 3, cost = 6, text = "HITS ALL AROUND FOR 80% WEAPON DAMAGE, +12% A RANK" },
          { name = "WAR CRY", lvl = 6, cost = 9, text = "HURTS AND SLOWS ALL WITHIN 7, 60% +10% A RANK" },
          { name = "LEAP", lvl = 10, cost = 10, text = "LEAPS UP TO 12 AND STRIKES WHERE IT LANDS" },
      } },
    { key = "sorcerer", name = "SORCERER", str = 10, dex = 20, vit = 15, ene = 35,
      life = 24, lpl = 1, lpv = 1.2, mana = 20, mpl = 2, mpe = 1.6,
      gear = { "STAFF" },
      text = "FIRE, FROST AND LIGHTNING. FRAIL, BUT DEADLY FROM AFAR.",
      skills = {
          { name = "FIREBALL", lvl = 1, cost = 7, text = "BURSTS FOR 4-8 FIRE AND HALF THE STAFF, +20% A RANK" },
          { name = "FROST NOVA", lvl = 3, cost = 9, text = "A RING OF ICE: 6-10 COLD, SLOWS, +30% A RANK" },
          { name = "CHAIN LIGHTNING", lvl = 6, cost = 8, text = "4-24 LIGHTNING, LEAPS TO FIVE MORE" },
          { name = "TELEPORT", lvl = 10, cost = 12, text = "TO WHERE THE CURSOR IS, UP TO 25" },
      } },
    { key = "hunter", name = "HUNTER", str = 15, dex = 30, vit = 20, ene = 15,
      life = 28, lpl = 1.5, lpv = 1.3, mana = 12, mpl = 1.5, mpe = 1.2,
      gear = { "SHORT BOW" },
      text = "BOW AND SPEED. KILLS BEFORE IT IS REACHED.",
      skills = {
          { name = "POWER SHOT", lvl = 1, cost = 3, text = "AN ARROW THAT PIERCES: 150% +20% A RANK" },
          { name = "MULTISHOT", lvl = 3, cost = 6, text = "A FAN OF ARROWS FOR 75% WEAPON DAMAGE" },
          { name = "EXPLOSIVE ARROW", lvl = 6, cost = 7, text = "BURSTS WHERE IT HITS: 100% +20% A RANK" },
          { name = "EVADE", lvl = 10, cost = 6, text = "A DASH, UNTOUCHABLE FOR A MOMENT" },
      } },
}

-- Life and mana a player's level and points make.
function D.next_xp(level: number): number
    return math.floor(80 * level ^ 1.6)
end

-- What creatures are: their life at a zone of the first level, the experience
-- they give, and their names as the zones deepen.
D.MOB = {
    ["arpg_core:zombie"]     = { hp = 15, xp = 10, names = { "ZOMBIE", "GHOUL", "PLAGUE WALKER", "GRAVE HORROR" } },
    ["arpg_core:skeleton"]   = { hp = 11, xp = 9, names = { "SKELETON", "BONE ARCHER", "BONE WARDEN", "DEATH ARCHER" } },
    ["arpg_core:imp"]        = { hp = 13, xp = 12, names = { "IMP", "FIRE IMP", "FLAME FIEND", "HELL IMP" } },
    ["arpg_core:grave_lord"] = { hp = 90, xp = 50, boss = "THE GRAVE LORD" },
    ["arpg_core:ember_wing"] = { hp = 96, xp = 60, boss = "EMBERWING" },
    ["arpg_crypt:custode"]   = { hp = 200, xp = 80, boss = "IL CUSTODE DELLE TOMBE" },
    ["arpg_core:butcher"]    = { hp = 70, xp = 45, boss = "THE BUTCHER", arena = true },
    -- What is broken for what is inside: no experience, a creature's drops.
    ["arpg_core:barrel"]     = { hp = 5, xp = 0, names = { "BARREL", "BARREL", "BARREL", "BARREL" }, prop = true },
    ["arpg_core:crate"]      = { hp = 6, xp = 0, names = { "CRATE", "CRATE", "CRATE", "CRATE" }, prop = true },
    ["arpg_core:urn"]        = { hp = 3, xp = 0, names = { "URN", "URN", "URN", "URN" }, prop = true },
} :: { [string]: MobDef }
D.UNITS = 1000   -- what every one of them has in the engine (arpg_core)
-- normal, champion, a named one, a lord
D.RANK = { [0] = { hp = 1, xp = 1 }, [1] = { hp = 3, xp = 3 }, [2] = { hp = 5, xp = 6 }, [3] = { hp = 1, xp = 1 } }
function D.hp_mult(level: number): number
    return 1 + (level - 1) * 0.45 + (level - 1) ^ 2 * 0.02
end
function D.dmg_mult(level: number): number
    return 0.6 + (level - 1) * 0.28
end
-- How much longer than their kind's a creature waits between blows: twice as
-- long in the first area, as their kind from the sixth on.
function D.blow_every(level: number): number
    return math.max(1, 2.2 - 0.2 * level)
end
-- The warrior's blows come this much sooner than anybody else's.
D.WARRIOR_PACE = 0.7
-- and land on whatever stands within this of the one struck, for this share.
D.CLEAVE_R, D.CLEAVE_SHARE = 1.8, 0.5
function D.tier(level: number): number
    return math.clamp(1 + (level - 1) // 3, 1, 4)
end
D.NAME_A = { "BONE", "ROT", "GRAVE", "ASH", "BLIGHT", "GORE", "DOOM", "GRIM", "HUSK", "MIRE" }
D.NAME_B = { "GRINDER", "MAW", "FANG", "SPINE", "HOWL", "REND", "SHROUD", "WAIL", "GNAW", "CLAW" }
-- The hireling's name, drawn when it is hired and kept: old names of the
-- northern kingdoms, men's and women's. A name, so not translated.
D.HELPER_NAMES = { "ALDRIC", "OSRIC", "GODWIN", "WULFSTAN", "EADRIC", "LEOFRIC", "CUTHBERT", "SIGERIC",
                   "WYSTAN", "OSWIN", "EDWY", "AELFRIC", "BEORN", "CYNRIC", "DUNSTAN", "EGBERT",
                   "GARMUND", "HEREWARD", "INGELD", "LEOFWINE", "ORDGAR", "REDWALD", "SAEWARD", "TOSTIG",
                   "WIGMUND", "WULFRIC", "BRIHTNOTH", "ATHELWOLD", "HROLF", "ULFKETIL", "THURKILL", "ORM",
                   "AELFGIFU", "EADGYTH", "HILD", "WYNFLAED", "GODGIFU", "MILDRYTH", "OSTHRYTH", "AETHELFLAED",
                   "SAETHRYTH", "EORMENGILD", "GUNHILD", "TOVA", "SIGRID", "ASTRITH" }

-- ===================================================================== items
-- An item is { b = base, r = rarity, l = level, x = unique, set or rare name,
-- a = { {affix, value}, ... } }, and on the wire and in storage a code:
-- "b.r.l.x.i=v;i=v".

local IT = {}

function IT.encode(it: Item): string
    local parts = {}
    for _, av in it.a do
        table.insert(parts, `{av[1]}={av[2]}`)
    end
    return `{it.b}.{it.r}.{it.l}.{it.x}.{table.concat(parts, ";")}`
end

function IT.decode(code: string): Item?
    local p = string.split(code, ".")
    if #p < 4 then
        return nil
    end
    local it: Item = { b = tonumber(p[1]) or 0, r = tonumber(p[2]) or 0, l = tonumber(p[3]) or 1,
                       x = tonumber(p[4]) or 0, a = {} }
    if D.BASES[it.b] == nil then
        return nil
    end
    if p[5] ~= nil and p[5] ~= "" then
        for _, kv in string.split(p[5], ";") do
            local q = string.split(kv, "=")
            local i, v = tonumber(q[1]), tonumber(q[2])
            if i ~= nil and v ~= nil and D.AFFIX[i] ~= nil then
                table.insert(it.a, { i, v })
            end
        end
    end
    return it
end

-- The unique or set piece an item is, or nil.
function IT.special(it: Item): Special?
    if it.r == 3 then
        return D.UNIQUE[it.x]
    elseif it.r == 4 then
        local set = D.SET[it.x // 10]
        return set and set.items[it.x % 10]
    end
    return nil
end

-- What it adds, by stat, besides its damage and defence.
function IT.stats(it: Item): {[string]: number}
    local out: { [string]: number } = {}
    local b = D.BASES[it.b]
    for k, v in (b.imp or {}) do
        out[k] = (out[k] or 0) + v
    end
    local sp = IT.special(it)
    if sp then
        for k, v in sp.s do
            out[k] = (out[k] or 0) + v
        end
    end
    for _, av in it.a do
        local st = D.AFFIX[av[1]].stat
        out[st] = (out[st] or 0) + av[2]
    end
    return out
end

-- Its damage or defence with what it has.
function IT.base_numbers(it: Item): (number, number, number)
    local b = D.BASES[it.b]
    local s = IT.stats(it)
    local ed = (s.ed or 0) / 100
    local dmin = math.floor(b.min * (1 + ed))
    local dmax = math.floor((b.max or 0) * (1 + ed)) + (s.maxd or 0)
    local def = math.floor(b.def * (1 + (s.edef or 0) / 100)) + (s.def or 0)
    return dmin, math.max(dmin, dmax), def
end

function IT.name(it: Item): string
    local b = D.BASES[it.b]
    local sp = IT.special(it)
    if sp then
        return sp.name
    elseif it.r == 2 then
        return `{D.RARE_A[it.x // 16 + 1] or "GRIM"} {D.RARE_B[it.x % 16 + 1] or "BITE"}`
    elseif it.r == 1 then
        local pre, suf = "", ""
        for _, av in it.a do
            local a = D.AFFIX[av[1]]
            if a.pre then
                pre = a.name .. " "
            else
                suf = " " .. a.name
            end
        end
        return pre .. b.name .. suf
    end
    return b.name
end

function IT.req(it: Item): number
    local b = D.BASES[it.b]
    local r = b.lvl
    local sp = IT.special(it)
    if it.r == 3 and sp then
        r = math.max(r, sp.lvl :: number)
    end
    for _, av in it.a do
        r = math.max(r, D.AFFIX[av[1]].lvl - 2)
    end
    return math.max(1, r)
end

-- What a merchant asks for it; a quarter of it is what they pay.
function IT.value(it: Item): number
    local b = D.BASES[it.b]
    local v = (10 + b.lvl * 6) * ({ 1, 3, 6, 15, 12 })[it.r + 1]
    for _, av in it.a do
        v += D.AFFIX[av[1]].lvl * 8
    end
    return math.floor(v)
end

-- Its lines as a tooltip shows them: text and colour.
function IT.lines(it: Item): { { any } }
    local b = D.BASES[it.b]
    local rc = D.RARITY[it.r]
    local out: { { any } } = { { IT.name(it), rc[2], rc[3], rc[4] } }
    if it.r >= 2 then
        table.insert(out, { b.name, rc[2], rc[3], rc[4] })
    end
    local dmin, dmax, def = IT.base_numbers(it)
    if D.CAT[b.cat].slot == "weapon" then
        table.insert(out, { `DAMAGE: {dmin} TO {dmax}`, 255, 255, 255 })
        table.insert(out, { string.format("SPEED: %.2f", b.spd), 200, 200, 200 })
    elseif def > 0 then
        table.insert(out, { `DEFENSE: {def}`, 255, 255, 255 })
    end
    table.insert(out, { `REQUIRED LEVEL: {IT.req(it)}`, 200, 200, 200 })
    if b.cls then
        table.insert(out, { `{D.CLASS[b.cls].name} ONLY`, 200, 200, 200 })
    end
    local s = IT.stats(it)
    for _, k in D.STAT_ORDER do
        local v = s[k]
        if v ~= nil and v ~= 0 then
            table.insert(out, { string.format(D.STAT[k], v), 120, 140, 255 })
        end
    end
    if it.r == 4 then
        local set = D.SET[it.x // 10]
        table.insert(out, { set.name, 70, 225, 70 })
        for k, v in set.two do
            table.insert(out, { "2 PIECES: " .. string.format(D.STAT[k], v), 60, 180, 60 })
        end
        for k, v in set.three do
            table.insert(out, { "3 PIECES: " .. string.format(D.STAT[k], v), 60, 180, 60 })
        end
    end
    return out
end

-- What lies on the ground and is not an item: gold, the belt's potions and
-- scrolls, the globes taken by walking over them.
function IT.loose(code: string): (string?, number)
    local c = string.sub(code, 1, 1)
    if c == "$" then
        return "gold", tonumber(string.sub(code, 2)) or 0
    elseif c == "!" then
        return ({ l = "lpot", m = "mpot", t = "tp" })[string.sub(code, 2, 2)], 1
    elseif c == "@" then
        return if string.sub(code, 2, 2) == "l" then "life" else "mana", 1
    elseif c == "%" then
        local k = tonumber(string.sub(code, 2)) or 0
        return if D.MAT[k] then "mat" else nil, k
    end
    return nil, 0
end
D.LOOSE_NAME = { lpot = "LIFE POTION", mpot = "MANA POTION", tp = "TOWN PORTAL SCROLL" } :: { [string]: string }

-- The pictures (mods arpg_icons, tools/make_arpg_icons.py): served as the
-- files of the model arpg_icons:all. An item's is its base's for its rarity,
-- the rarer the richer.
function D.pic(name: string): string
    return `model.arpg_icons_all.icon_{name}.png`
end
function D.file(b: number): string
    return (string.gsub(string.gsub(string.lower(D.BASES[b].name), "'", ""), " ", "_"))
end
function D.icon(it: Item): string
    return D.pic(`{D.file(it.b)}_{math.clamp(it.r, 0, 4)}`)
end

-- The materials: what creatures, things broken and chests leave besides
-- items, kept in a pouch by count (none of them takes a square of the bag),
-- for the smith's and the others' crafts, enchantments and upgrades to come,
-- and asked for by the town's quests. "%k" on the ground. Appended only.
D.MAT = {
    { key = "iron_ore", name = "IRON ORE" },
    { key = "leather_hide", name = "LEATHER HIDE" },
    { key = "bone", name = "BONE" },
    { key = "arcane_dust", name = "ARCANE DUST" },
    { key = "ruby", name = "RUBY" },
    { key = "soul_shard", name = "SOUL SHARD" },
    { key = "ember_essence", name = "EMBER ESSENCE" },
    { key = "drake_scale", name = "DRAKE SCALE" },
}
D.POUCH = 99   -- of each, at most

local IDOLS = require("@self/idols")
D.IDOLS = IDOLS.LIST
-- What each kind leaves, and how often: { material, chance }.
D.MAT_DROP = {
    ["arpg_core:zombie"] = { { 2, 0.12 }, { 3, 0.14 } },
    ["arpg_core:skeleton"] = { { 3, 0.28 } },
    ["arpg_core:imp"] = { { 7, 0.18 }, { 4, 0.10 } },
    ["arpg_core:barrel"] = { { 1, 0.30 }, { 2, 0.10 } },
    ["arpg_core:crate"] = { { 1, 0.35 }, { 2, 0.12 } },
    ["arpg_core:urn"] = { { 4, 0.35 }, { 3, 0.12 } },
} :: { [string]: { { number } } }
-- And the lords, every time: { material, how many }.
D.MAT_BOSS = {
    ["arpg_core:butcher"] = { { 2, 3 }, { 3, 3 }, { 6, 1 } },
    ["arpg_core:grave_lord"] = { { 5, 1 }, { 6, 1 } },
    ["arpg_core:ember_wing"] = { { 8, 2 }, { 7, 2 }, { 6, 1 } },
    ["arpg_crypt:custode"] = { { 6, 3 }, { 5, 2 } },
} :: { [string]: { { number } } }

-- The town's quests, a chain for each of its people, one at a time: talked
-- to, they offer the next of theirs once a character is of its level; done,
-- they pay for it. kill: n of a kind ("rank1" any champion or better,
-- "rank2" a named one or a lord); collect: n of a material, handed over.
-- Appended only, per giver: a character's place in each chain is saved.
type Quest = { name: string, text: string, kind: string, what: any, n: number, lvl: number, rar: number }
D.QUESTS = {
    guard = {
        { name = "THE RESTLESS DEAD", text = "THE DEAD WALK THE GREY WASTE. PUT TWELVE OF THEM BACK IN THE GROUND.",
          kind = "kill", what = "arpg_core:zombie", n = 12, lvl = 1, rar = 1 },
        { name = "THE BUTCHER", text = "SOMETHING HUGE CARVES UP WHOEVER GOES NORTH OF THE OLD ROAD. KILL IT.",
          kind = "kill", what = "arpg_core:butcher", n = 1, lvl = 2, rar = 2 },
        { name = "BONES THAT WALK", text = "THE SKELETONS SHOOT AT OUR CARTS. BREAK TWENTY OF THEM.",
          kind = "kill", what = "arpg_core:skeleton", n = 20, lvl = 4, rar = 1 },
        { name = "FIRE IN THE BARROWS", text = "IMPS BURN THE BARROWS' GRASS. PUT OUT TWENTY.",
          kind = "kill", what = "arpg_core:imp", n = 20, lvl = 6, rar = 2 },
        { name = "CHAMPIONS OF DEATH", text = "THE STRONGEST OF THE DEAD LEAD THE OTHERS. SLAY TEN CHAMPIONS.",
          kind = "kill", what = "rank1", n = 10, lvl = 8, rar = 2 },
    },
    smith = {
        { name = "ORE FOR THE FORGE", text = "MY FORGE IS COLD. BRING ME SIX IRON ORE FROM THE WASTE'S BARRELS AND CRATES.",
          kind = "collect", what = 1, n = 6, lvl = 1, rar = 1 },
        { name = "HIDES FOR STRAPS", text = "STRAPS DON'T MAKE THEMSELVES. SIX LEATHER HIDES.",
          kind = "collect", what = 2, n = 6, lvl = 3, rar = 1 },
        { name = "SCALES OF THE WING", text = "EMBERWING'S SCALES TAKE A TEMPER LIKE NOTHING ELSE. BRING ME TWO.",
          kind = "collect", what = 8, n = 2, lvl = 8, rar = 2 },
    },
    jeweler = {
        { name = "RED STONES", text = "THE CHAMPIONS OF THE DEAD CARRY RUBIES. THREE, IF YOU PLEASE.",
          kind = "collect", what = 5, n = 3, lvl = 3, rar = 1 },
        { name = "THE NAMED ONES", text = "THE DEAD THAT HAVE NAMES WEAR THE BEST RINGS. SLAY FOUR OF THEM.",
          kind = "kill", what = "rank2", n = 4, lvl = 5, rar = 2 },
        { name = "SHARDS OF SOULS", text = "THE LORDS' SOULS HARDEN INTO SHARDS WHEN THEY FALL. BRING ME TWO.",
          kind = "collect", what = 6, n = 2, lvl = 6, rar = 2 },
    },
    alchemist = {
        { name = "BONE MEAL", text = "MY TONICS NEED BONE. EIGHT, FROM THE DEAD OUT EAST.",
          kind = "collect", what = 3, n = 8, lvl = 1, rar = 1 },
        { name = "ARCANE DUST", text = "THE BARROWS' URNS HOLD ARCANE DUST. EIGHT MEASURES.",
          kind = "collect", what = 4, n = 8, lvl = 5, rar = 1 },
        { name = "EMBERS IN A JAR", text = "AN IMP'S EMBER, BOTTLED, IS WORTH ITS WEIGHT IN GOLD. SIX OF THEM.",
          kind = "collect", what = 7, n = 6, lvl = 6, rar = 2 },
    },
} :: { [string]: { Quest } }
D.GIVERS = { "guard", "smith", "jeweler", "alchemist" }
D.GIVER_NAME = { smith = "THE SMITH", jeweler = "THE JEWELLER", alchemist = "THE ALCHEMIST",
                 guard = "THE GATE WARDEN" } :: { [string]: string }
-- What a quest pays: gold and experience by its level, and an item of at
-- least its rarity at the character's level.
function D.quest_pay(q: Quest): (number, number)
    return 80 * q.lvl + 40, math.floor(D.next_xp(q.lvl) * 0.4)
end
function D.quest_line(q: Quest, c: number): string
    if q.kind == "collect" then
        return `{D.MAT[q.what].name}  {math.min(c, q.n)}/{q.n}`
    end
    local what = if q.what == "rank1" then "CHAMPIONS" elseif q.what == "rank2" then "NAMED ONES"
                 else (D.MOB[q.what] and (D.MOB[q.what].boss or (D.MOB[q.what].names :: { string })[1] .. "S")) or "?"
    return `{what}  {math.min(c, q.n)}/{q.n}`
end

-- ==================================================================== layout
-- Cells of a grid G wide round the town at OX, OZ. Each area sits in one
-- cell, a main room and a bulge or two, and a corridor five wide runs from its
-- middle to the middle of the area it is reached from. Everything else is
-- high ground two nodes up, which nobody walks on.

local L = {}
L.OX, L.OZ, L.G = 1024, 1024, 48
-- Where arpg_crypt draws the crypt (its DX, DZ): the ground over it is open.
L.CRYPT_DX, L.CRYPT_DZ = 1317, 1013
L.ZONE = { [0] = "ASHBURY", "THE GREY WASTE", "THE BARROWS", "THE CRYPT" } :: { [number]: string }

L.AREAS = {
    { key = "town", i = 0, j = 0, zone = 0, level = 1, kind = "town" },
    { key = "a1", i = 1, j = 0, zone = 1, level = 1, from = "town", waypoint = true },
    { key = "a2", i = 2, j = 0, zone = 1, level = 2, from = "a1" },
    -- The Butcher's den: a branch (its shape is a branch's: worlds made before
    -- it was there keep their ground), the Butcher and four of the dead in it.
    { key = "b1", i = 2, j = 1, zone = 1, level = 3, from = "a2", kind = "branch", boss = "arpg_core:butcher",
      minion = "arpg_core:zombie" },
    { key = "a3", i = 2, j = -1, zone = 1, level = 3, from = "a2" },
    { key = "a4", i = 3, j = -1, zone = 1, level = 4, from = "a3" },
    { key = "b2", i = 3, j = -2, zone = 1, level = 5, from = "a4", kind = "branch" },
    { key = "a5", i = 4, j = -1, zone = 1, level = 5, from = "a4", kind = "lair", boss = "arpg_core:grave_lord",
      minion = "arpg_core:zombie" },
    { key = "a6", i = 5, j = -1, zone = 2, level = 6, from = "a5", waypoint = true },
    { key = "a7", i = 5, j = 0, zone = 2, level = 6, from = "a6" },
    { key = "a8", i = 6, j = 0, zone = 2, level = 7, from = "a7" },
    { key = "b3", i = 6, j = -1, zone = 2, level = 8, from = "a8", kind = "branch" },
    { key = "a9", i = 7, j = 0, zone = 2, level = 8, from = "a8" },
    { key = "b4", i = 8, j = 0, zone = 2, level = 9, from = "a9", kind = "branch" },
    { key = "a10", i = 7, j = 1, zone = 2, level = 9, from = "a9", kind = "lair", boss = "arpg_core:ember_wing",
      minion = "arpg_core:imp" },
    { key = "crypt", i = 8, j = 1, zone = 3, level = 10, from = "a10", kind = "crypt", waypoint = true },
} :: { any }
L.BY_KEY = {} :: { [string]: number }
L.RECTS = {} :: { { number } }      -- every open rectangle: { x0, z0, x1, z1, area }
L.BUCKET = {} :: { [number]: { { number } } }     -- cell -> the rectangles that touch it

local function cell_key(i: number, j: number): number
    return (i + 100) * 1000 + (j + 100)
end

local function add_rect(x0: number, z0: number, x1: number, z1: number, area: number)
    local r = { math.min(x0, x1), math.min(z0, z1), math.max(x0, x1), math.max(z0, z1), area }
    table.insert(L.RECTS, r)
    local g = L.G
    for i = (r[1] - L.OX + g // 2) // g, (r[3] - L.OX + g // 2) // g do
        for j = (r[2] - L.OZ + g // 2) // g, (r[4] - L.OZ + g // 2) // g do
            local k = cell_key(i, j)
            L.BUCKET[k] = L.BUCKET[k] or {}
            table.insert(L.BUCKET[k], r)
        end
    end
end

function L.shape(n: number, a: any)
    L.BY_KEY[a.key] = n
    a.cx, a.cz = L.OX + a.i * L.G, L.OZ + a.j * L.G
    local h1, h2 = hash(a.i, a.j, 31), hash(a.i, a.j, 32)
    local hw, hd
    if a.kind == "town" then
        hw, hd = 20, 20
    elseif a.kind == "branch" then
        hw, hd = 9 + math.floor(h1 * 4), 9 + math.floor(h2 * 4)
    elseif a.kind == "lair" then
        hw, hd = 17 + math.floor(h1 * 3), 17 + math.floor(h2 * 3)
    else
        hw, hd = 13 + math.floor(h1 * 6), 13 + math.floor(h2 * 6)
    end
    a.hw, a.hd = hw, hd
    if a.kind == "crypt" then
        -- The ground over arpg_crypt's floors, from just before its
        -- mausoleum to past the third floor's east wall.
        local x0, z0 = L.CRYPT_DX + 71, L.CRYPT_DZ + 43
        add_rect(x0, z0, L.CRYPT_DX + 167, L.CRYPT_DZ + 76, n)
        a.cx, a.cz = L.CRYPT_DX + 74, L.CRYPT_DZ + 59
        a.hw, a.hd = 3, 15
    else
        add_rect(a.cx - hw, a.cz - hd, a.cx + hw, a.cz + hd, n)
        if a.kind ~= "town" then
            -- A bulge or two, so a room is not a box.
            for k = 1, 1 + math.floor(hash(a.i, a.j, 33) * 2) do
                local along = hash(a.i, a.j, 34 + k) < 0.5
                local s = if hash(a.i, a.j, 40 + k) < 0.5 then -1 else 1
                local bw, bd = 5 + math.floor(hash(a.i, a.j, 45 + k) * 4), 5 + math.floor(hash(a.i, a.j, 50 + k) * 4)
                local bx = if along then a.cx + s * (hw - 1) else a.cx + math.floor((hash(a.i, a.j, 55 + k) - 0.5) * hw)
                local bz = if along then a.cz + math.floor((hash(a.i, a.j, 60 + k) - 0.5) * hd) else a.cz + s * (hd - 1)
                add_rect(math.max(bx - bw, a.cx - 21), math.max(bz - bd, a.cz - 21), math.min(bx + bw, a.cx + 21),
                         math.min(bz + bd, a.cz + 21), n)
            end
        end
    end
end
-- A corridor five wide from an area's middle to the middle of the one before it.
function L.corridor(n: number, a: any)
    if a.from then
        local f = L.AREAS[L.BY_KEY[a.from]]
        if f.j == a.j then
            add_rect(math.min(f.cx, a.cx), a.cz - 2, math.max(f.cx, a.cx), a.cz + 2, n)
        else
            add_rect(a.cx - 2, math.min(f.cz, a.cz), a.cx + 2, math.max(f.cz, a.cz), n)
        end
    end
end
-- An area's own rooms (its main rectangle and bulges), apart from the corridor
-- that joins it to the one before: a den is shut where that corridor leaves them.
function L.rooms(n: number): { { number } }
    local out = {}
    for _, r in L.RECTS do
        if r[5] == n then table.insert(out, r) end
    end
    return out
end
for n, a in L.AREAS do L.shape(n, a); a.rooms = L.rooms(n) end
-- The cell of the town's arch (opening 0), in the high ground of its north edge.
add_rect(L.OX, L.OZ - 21, L.OX, L.OZ - 21, 1)
-- The corridors: from each area's middle to the middle of the one before it.
for n, a in L.AREAS do L.corridor(n, a) end

-- The area a column is in, or 0 for the high ground.
function L.at(x: number, z: number): number
    x, z = math.floor(x), math.floor(z)
    local list = L.BUCKET[cell_key((x - L.OX + L.G // 2) // L.G, (z - L.OZ + L.G // 2) // L.G)]
    if list then
        for _, r in list do
            if x >= r[1] and x <= r[3] and z >= r[2] and z <= r[4] then
                return r[5]
            end
        end
    end
    return 0
end

-- A place's level: its area's, and down in the crypt the floor's.
-- Come by a survival site (mods/keys' keys:level), every area is d - 4
-- levels off its own (d 1 three easier, d 10 six harder), never under 1: set
-- by whoever came last, on the server, which is where the creatures are made.
L.bonus = 0

function L.level_at(x: number, y: number, z: number): number
    local n = L.at(x, z)
    local a = L.AREAS[n]
    if a == nil then
        return 1
    end
    if a.kind == "crypt" and y < GROUND - 1 then
        return math.max(1, L.bonus + (if x >= L.CRYPT_DX + 138 then 12 elseif x >= L.CRYPT_DX + 110 then 11 else 10))
    end
    return if a.slot then a.level else math.max(1, a.level + L.bonus)
end

-- The town's places, around its middle.
L.TX, L.TZ = L.OX, L.OZ
-- The hall a player from the sandbox arrives in (opening 0 in its north
-- wall), cells x0..x1, z0..z1: under its roof the camera is the eye's, out
-- of its door into the town the camera rises to the view from above.
L.HALL = { L.TX - 5, L.TZ - 21, L.TX + 5, L.TZ - 12 }
L.HALL_BOXES = {} :: { { any } }
function L.in_hall(x: number, y: number, z: number): boolean
    local h = L.HALL
    return x >= h[1] and x < h[3] + 1 and z >= h[2] and z < h[4] and y < GROUND + 4
end
-- The crypt's way out (arpg_crypt): a corridor and a room under a roof east
-- of its third floor, below the high ground. The camera comes down to the eye
-- there, as in the hall.
function L.in_exit(x: number, y: number, z: number): boolean
    return x >= L.CRYPT_DX + 164 and x < L.CRYPT_DX + 180 and z >= L.CRYPT_DZ + 52 and z < L.CRYPT_DZ + 67 and
           y < GROUND - 1 and y > 8
end
L.SPAWN = { L.TX + 0.5, GROUND, L.TZ + 4.5 }
L.NPCS = {
    { kind = "smith", name = "THE SMITH", x = L.TX - 12, z = L.TZ - 9 },
    { kind = "alchemist", name = "THE ALCHEMIST", x = L.TX + 12, z = L.TZ - 9 },
    { kind = "jeweler", name = "THE JEWELLER", x = L.TX - 12, z = L.TZ + 9 },
    { kind = "guard", name = "THE GATE WARDEN", x = L.TX + 17, z = L.TZ + 4 },
}
L.STASH = { L.TX + 5, L.TZ + 7 }
L.TP_SPOTS = {} :: { { number } }
for k = 0, 7 do
    table.insert(L.TP_SPOTS, { L.TX - 7 + 2 * k + 0.5, GROUND, L.TZ + 12.5 })
end

-- The waypoints: the town's by its gate, and the first area of each zone's.
L.WPS = { { name = "ASHBURY", x = L.TX + 13, z = L.TZ + 6 } } ::
    { { name: string, x: number, z: number, area: string? } }
for _, a in L.AREAS do
    if a.waypoint then
        local f = L.AREAS[L.BY_KEY[a.from]]
        -- Between the middle and the way in, so it is the first thing met.
        local dx, dz = math.sign(f.cx - a.cx), math.sign(f.cz - a.cz)
        local x, z = a.cx + dx * 6 + (if dx == 0 then 4 else 0), a.cz + dz * 6 + (if dz == 0 then 4 else 0)
        if a.kind == "crypt" then
            x, z = L.CRYPT_DX + 73, L.CRYPT_DZ + 50
        end
        table.insert(L.WPS, { name = L.ZONE[a.zone], x = x, z = z, area = a.key })
    end
end

-- The encounters: packs where each area's hash put them, and in a lair its
-- lord. Each is { area, x, z, members = { {kind, rank} }, name }.
L.ENC = {} :: { any }
L.CHESTS = {} :: { { x: number, z: number, level: number, area: number } }
-- what is broken for what is inside: { x, z, area, kind }
L.PROPS = {} :: { { x: number, z: number, area: number, kind: string } }
-- The traps: now and then a spot in an area that goes off when somebody steps
-- near it, once a world: a burst of fire, the floor gone electric in patches,
-- a wave of spikes along the floor, a freezing mist that slows, a cloud of
-- poison, or a horde of champions. { x, z, area, kind, level }
L.TRAPS = {} :: { { x: number, z: number, area: number, kind: string, level: number } }
local KINDS = { [1] = { "zombie", "zombie", "skeleton" }, [2] = { "zombie", "skeleton", "imp", "imp" } } ::
    { [number]: { string } }
function L.populate(n: number, a: any)
    if a.kind == "town" or a.kind == "crypt" then
        return
    end
    local spots: { { number } } = {}
    local function free_spot(salt: number): (number, number)
        for t = 0, 30 do
            local x = a.cx - a.hw + 4 + math.floor(hash(n, t, salt) * (2 * a.hw - 7))
            local z = a.cz - a.hd + 4 + math.floor(hash(t, n, salt + 1) * (2 * a.hd - 7))
            local ok = true
            for _, s in spots do
                if (s[1] - x) ^ 2 + (s[2] - z) ^ 2 < 64 then
                    ok = false
                end
            end
            for _, w in L.WPS do
                if (w.x - x) ^ 2 + (w.z - z) ^ 2 < 100 then
                    ok = false
                end
            end
            if ok then
                table.insert(spots, { x, z })
                return x, z
            end
        end
        return a.cx, a.cz
    end
    -- Fewer and smaller packs where a character is new.
    local groups = if a.kind == "branch" or a.kind == "lair" then 2 else
                   math.min(4, 1 + (a.level + 1) // 2 + math.floor(hash(n, 1, 70) * 2))
    for g = 1, groups do
        local kinds = KINDS[a.zone]
        local kind = "arpg_core:" .. kinds[1 + math.floor(hash(n, g, 71) * #kinds)]
        local roll = hash(n, g, 72)
        local e: any = { area = n, members = {} }
        e.x, e.z = free_spot(80 + g * 3)
        if (a.kind == "branch" and g == 1) or (roll < 0.15 and a.kind ~= "lair") then
            for _ = 1, 2 + a.level // 4 do
                table.insert(e.members, { kind, 1 })
            end
        elseif roll < 0.25 then
            e.name = D.NAME_A[1 + math.floor(hash(n, g, 73) * #D.NAME_A)] ..
                     string.lower(D.NAME_B[1 + math.floor(hash(n, g, 74) * #D.NAME_B)])
            table.insert(e.members, { kind, 2 })
            for _ = 1, 3 do
                table.insert(e.members, { kind, 0 })
            end
        else
            for _ = 1, 2 + math.floor(hash(n, g, 75) * 2) + a.level // 3 do
                table.insert(e.members, { kind, 0 })
            end
        end
        table.insert(L.ENC, e)
    end
    if a.boss then
        local e: any = { area = n, x = a.cx, z = a.cz, members = { { a.boss, 3 } }, name = D.MOB[a.boss].boss,
                    slot = a.slot }
        for _ = 1, 4 do
            table.insert(e.members, { a.minion, 0 })
        end
        table.insert(L.ENC, e)
    end
    if a.kind ~= "field" and a.kind ~= nil then
        local x, z = free_spot(90)
        table.insert(L.CHESTS, { x = x, z = z, level = a.level, area = n })
    end
    -- Things to break, a few an area: barrels and crates, and in the Barrows urns.
    local kinds = if a.zone == 1 then { "barrel", "barrel", "crate" } else { "barrel", "crate", "urn", "urn" }
    for j = 1, 3 + n % 3 do
        local x, z = free_spot(110 + j)
        table.insert(L.PROPS, { x = x, z = z, area = n,
                                kind = "arpg_core:" .. kinds[1 + math.floor(hash(n, j, 120) * #kinds)] })
    end
    -- A trap in most areas past the first, none in a lord's lair (the lord is
    -- enough): fire, shock, or -- rarer, and later -- a horde.
    if a.kind ~= "lair" and not a.boss and a.level >= 2 and hash(n, 7, 130) < 0.75 then
        local x, z = free_spot(140)
        local r = hash(n, 8, 131)
        local kind = if r < 0.24 then "fire" elseif r < 0.42 then "shock" elseif r < 0.58 then "spikes"
                     elseif r < 0.72 then "frost" elseif r < 0.86 or a.level < 3 then "gas" else "horde"
        table.insert(L.TRAPS, { x = x, z = z, area = n, kind = kind, level = a.level })
    end
end
for n, a in L.AREAS do L.populate(n, a) end

-- A survival site's lands (mods/keys' keys:level), in its slot's square: a
-- path of 3 + d areas from a first one -- each a step east, north or south
-- of the last, never back onto one -- with a branch off it from d 3 and a
-- second from d 6, and at its end a lair and its lord: the Barrows' ember
-- wing from d 6, the Grey Waste's grave lord before. Levels from 2 d - 3,
-- one up every three areas. Shaped and filled as the lands' own areas are,
-- so the ground is made by the same stage; the first area is where the
-- player starts. A function of the slot, d and the seed.
L.SLOTS = {} :: { [number]: number }   -- slot -> the index in L.AREAS of its first area
function L.add_level(slot: number, d: number, seed: number): number
    if L.SLOTS[slot] then return L.SLOTS[slot] end
    local ox, oz = 8192 + (slot % 16) * 2048 + 1024, (slot // 16) * 2048 + 1024
    local i0, j0 = (ox - L.OX) // L.G, (oz - L.OZ) // L.G
    local st = (seed + slot * 7919) % 2147483647 + 1
    local function roll(): number
        st = (st * 48271) % 2147483647
        return st / 2147483647
    end
    local zone = if d >= 6 then 2 else 1
    local taken: { [number]: boolean } = { [cell_key(i0, j0)] = true }
    local path = { { i = i0, j = j0 } }
    local count = math.min(10, 3 + d)
    while #path < count do
        local last = path[#path]
        local dirs = { { 1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 0 } }
        local ok = false
        for _ = 1, 8 do
            local dd = dirs[1 + math.floor(roll() * #dirs)]
            local ni, nj = last.i + dd[1], last.j + dd[2]
            if not taken[cell_key(ni, nj)] and math.abs(nj - j0) <= 3 then
                taken[cell_key(ni, nj)] = true
                table.insert(path, { i = ni, j = nj })
                ok = true
                break
            end
        end
        if not ok then
            local ni = last.i + 1
            taken[cell_key(ni, last.j)] = true
            table.insert(path, { i = ni, j = last.j })
        end
    end
    local first = #L.AREAS + 1
    local function add(a: any)
        table.insert(L.AREAS, a)
        local n = #L.AREAS
        L.shape(n, a)
        a.rooms = L.rooms(n)
        L.corridor(n, a)
        L.populate(n, a)
    end
    for k, c in path do
        local a: any = { key = `s{slot}_{k}`, i = c.i, j = c.j, zone = zone, level = math.max(1, 2 * d - 3 + (k - 1) // 3),
                         slot = slot, from = if k > 1 then `s{slot}_{k - 1}` else nil }
        if k == #path then
            a.kind = "lair"
            a.boss = if zone == 2 then "arpg_core:ember_wing" else "arpg_core:grave_lord"
            a.minion = if zone == 2 then "arpg_core:imp" else "arpg_core:zombie"
        end
        add(a)
    end
    -- The branches: off a middle area, onto a cell nobody took.
    for b = 1, (if d >= 6 then 2 elseif d >= 3 then 1 else 0) do
        local at = path[1 + math.floor(#path * b / 3)]
        for _, dd in { { 0, 1 }, { 0, -1 }, { -1, 0 } } do
            local ni, nj = at.i + dd[1], at.j + dd[2]
            if not taken[cell_key(ni, nj)] then
                taken[cell_key(ni, nj)] = true
                local from = 1
                for k, c in path do
                    if c == at then from = k end
                end
                add({ key = `s{slot}_b{b}`, i = ni, j = nj, zone = zone, level = math.max(1, 2 * d - 2), slot = slot,
                      kind = "branch", from = `s{slot}_{from}` })
                break
            end
        end
    end
    L.SLOTS[slot] = first
    return first
end

-- ==================================================================== server

if serving then
    -- A site's level: its lands added (and kept, "slots": "slot d seed;..."
    -- for the next start), the player put in its first area, the way out in a
    -- block of rock by that area's west edge, hidden (mods/keys).
    local level_slot: { [number]: number } = {}
    local function niche(a: any): (number, number, number)
        local x0 = a.cx - a.hw + 1
        for x = x0, x0 + 3 do
            for z = a.cz - 2, a.cz + 2 do
                for y = GROUND, GROUND + 3 do core.set_block(x, y, z, core.node_id("arpg_core:rock")) end
            end
        end
        core.set_block(x0 + 2, GROUND, a.cz, 0)
        core.set_block(x0 + 2, GROUND + 1, a.cz, 0)
        return x0 + 2, GROUND, a.cz
    end
    -- A site's lands as areas of this file's own (L.add_level): when the arpg
    -- has no zones to lay them out of (lands of zones, below).
    local function site_by_areas(ev: { player: number, slot: number, d: number, seed: number })
        local known = core.storage_get("slots")
        if not string.find(known, `{ev.slot} `, 1, true) then
            core.storage_set("slots", known .. `{ev.slot} {ev.d} {ev.seed};`)
        end
        local n = L.add_level(ev.slot, ev.d, ev.seed)
        local a = L.AREAS[n]
        level_slot[ev.player] = ev.slot
        local ex, ey, ez = niche(a)
        core.player_place(ev.player, a.cx + 0.5, GROUND, a.cz + 0.5, 1, 0, 0)
        core.player_spawn(ev.player, a.cx + 0.5, GROUND, a.cz + 0.5, true)
        core.event.emit("keys:start", { player = ev.player, slot = ev.slot, ex = ex, ey = ey, ez = ez })
        core.notice(ev.player, "Terre nuove, dietro questo portale. Il loro signore aspetta nel covo in fondo.")
        core.log(`arpg_game: slot {ev.slot}'s lands, d {ev.d}, from area {n}`)
    end
    core.event.on("core:world_ready", function()
        for slot, d, seed in string.gmatch(core.storage_get("slots"), "(%d+) (%d+) (%d+);") do
            L.add_level(tonumber(slot) :: number, tonumber(d) :: number, tonumber(seed) :: number)
        end
    end)
    -- A lair's lord dead in a site's lands: that level done for whoever is in
    -- it, and a way back to its first area opened (a portal of this world;
    -- only now, since linked portals lead both ways).
    function L.level_done(e: any)
        local first = L.AREAS[L.SLOTS[e.slot]]
        local here = L.AREAS[e.area]
        -- Both facing -x: the camera looks from -x -z, and sees their fronts.
        -- Lands of zones are one area: from beside the lord to beside the start.
        local ax, az = here.cx + 0.5, here.cz + 4.5
        local bx, bz = first.cx - 3.5, first.cz + 4.5
        if first.kind == "zoned" then
            ax, az = e.x + 0.5, e.z + 3.5
            bx, bz = first.cx + 0.5, first.cz + 2.5
        end
        local a = core.portal_open(ax, GROUND + 1, az, 1, -1, 0, 0.5, 1.0)
        local b = core.portal_open(bx, GROUND + 1, bz, 1, -1, 0, 0.5, 1.0)
        if a >= 0 and b >= 0 then core.portal_link(a, b) end
        for p, slot in level_slot do
            if slot == e.slot then
                core.event.emit("keys:cleared", { player = p, slot = slot })
                core.notice(p, "Il signore e' caduto. Un varco riporta alla prima terra: li' qualcosa si e' aperto.")
            end
        end
    end

    core.net.open()

    -- Opening 0, where a player from the sandbox comes in: an arch in the
    -- town's north edge, facing into it (+Z); the server puts them four in front.
    core.set_portal(0, L.TX + 0.5, GROUND + 1, L.TZ - 21 + 0.5)

    local SV = {}
    SV.players = {} :: { [number]: PState }   -- player id -> state

    -- The sounds of what is done (tools/make_arpg_sounds.py), for everybody near,
    -- where it happens. A world's client code cannot play a sound (it is the
    -- server's to say), so they go out from here beside the fx that draw them.
    -- The same one twice within 40 ms is one: a volley of nine arrows is one
    -- twang, a chain of lightning one crack.
    local sfx_at: { [string]: number } = {}
    function SV.sfx(name: string, x: number, y: number, z: number)
        if clock - (sfx_at[name] or -1) < 0.04 then
            return
        end
        sfx_at[name] = clock
        core.play_sound(`arpg_game:{name}`, x, y, z)
    end

    -- One of a player's own (a potion, gold, a level), at their body.
    function SV.sfx_on(p: number, name: string)
        local x, y, z = core.player_pos(p)
        if x ~= nil then
            SV.sfx(name, x, y, z)
        end
    end
    SV.mobs = {} :: { [number]: MobInfo }      -- creature id -> what this file knows of it
    SV.killed = {} :: { [number]: boolean }    -- creature id -> true, struck down by a player
    SV.npc = {} :: { [number]: Npc }       -- creature id -> the town's person it is
    SV.ground = {} :: { [number]: { code: string, x: number, y: number, z: number } }    -- id -> { code, x, y, z }
    SV.proj = {} :: { Proj }      -- in flight
    SV.portals = {} :: { [number]: { [string]: number } }   -- player id -> their town portal
    SV.enc = {} :: { [number]: EncState }       -- encounter -> its state
    SV.chest_open = {} :: { [number]: boolean }
    SV.props = {} :: { [number]: number }     -- a breakable thing standing, by id -> its place in L.PROPS
    SV.prop_st = {} :: { [number]: PropSt }   -- by place: { id = while it stands, broken = once it is }
    SV.next_id = 1
    SV.was_anybody = false

    local B: { [string]: number } = {}      -- block ids, read once the world runs
    local function blocks()
        if B.grass then
            return
        end
        for _, n in { "grass", "moss", "dirt", "rock", "cobble", "mossy", "grave", "brazier", "waystone", "planks",
                      "awning", "cliff", "highland", "flags", "roof", "stash", "coffer", "coffer_open" } do
            B[n] = core.node_id("arpg_core:" .. n)
        end
    end

    -- ------------------------------------------------- lands of zones
    --
    -- A survival site's lands laid out of the arpg's zones (mods/zones, built
    -- in a player's workshop) when there are any, else of this file's areas as
    -- before (site_by_areas); and an admin's /zone try here. A zone's floor is
    -- its lowest layer, laid at the lands' floor (GROUND - 1), so whatever
    -- stands on it stands at GROUND as everything here does. The whole level
    -- is one area of the lands (L.at), at the site's level; by marker:
    --   start    where a player comes in, the site's way out beside it
    --   mob      a pack of the zone's creatures, bigger with the level; now
    --            and then a champion and its three
    --   exit     the lord and four of its kin: down, the lands are done
    --   loot     a chest
    --   trigger  a thing to break, a barrel, a crate or an urn
    type ZLands = { tag: string, kind: string, player: number, slot: number, d: number, seed: number,
                    marks: { { any } }, area: number?, start: { number }? }
    local zlands: { [string]: ZLands } = {}
    local function zl(tag: string): ZLands
        local z = zlands[tag]
        if z ~= nil then
            return z
        end
        local fresh: ZLands = { tag = tag, kind = "try", player = 0, slot = -1, d = 1, seed = 0, marks = {} }
        zlands[tag] = fresh
        return fresh
    end
    core.event.on("zones:mark", function(ev)
        table.insert(zl(ev.tag).marks, { ev.kind, ev.x, ev.y, ev.z })
    end)

    -- What the markers stand for, the lands made one area of them.
    local function fill(z: ZLands, x1: number, z1: number, x2: number, z2: number)
        local zone = if z.d >= 6 then 2 else 1
        local level = math.max(1, 2 * z.d - 3)
        local st = { (x1 + x2) // 2, (z1 + z2) // 2 }
        for _, m in z.marks do
            if m[1] == "start" then
                st = { m[2], m[4] }
                break
            end
        end
        local a: any = { key = `zone {z.tag}`, zone = zone, level = level, kind = "zoned",
                         slot = if z.slot >= 0 then z.slot else nil, cx = st[1], cz = st[2],
                         hw = (x2 - x1) // 2, hd = (z2 - z1) // 2, i = 0, j = 0 }
        table.insert(L.AREAS, a)
        local n = #L.AREAS
        L.BY_KEY[a.key] = n
        add_rect(x1, z1, x2, z2, n)
        z.area, z.start = n, st
        if z.slot >= 0 then
            L.SLOTS[z.slot] = n
        end
        blocks()
        local kinds = KINDS[zone]
        local boss = if zone == 2 then "arpg_core:ember_wing" else "arpg_core:grave_lord"
        local minion = if zone == 2 then "arpg_core:imp" else "arpg_core:zombie"
        local packs, chests, props = 0, 0, 0
        for k, m in z.marks do
            local x, mz = m[2], m[4]
            if m[1] == "mob" then
                local kind = "arpg_core:" .. kinds[1 + math.floor(hash(x, mz, 71) * #kinds)]
                local e: any = { area = n, x = x, z = mz, members = {} }
                if hash(x, mz, 72) < 0.2 then
                    e.name = D.NAME_A[1 + math.floor(hash(x, mz, 73) * #D.NAME_A)] ..
                             string.lower(D.NAME_B[1 + math.floor(hash(x, mz, 74) * #D.NAME_B)])
                    table.insert(e.members, { kind, 2 })
                    for _ = 1, 3 do table.insert(e.members, { kind, 0 }) end
                else
                    for _ = 1, 2 + math.floor(hash(x, mz, 75) * 2) + level // 3 do
                        table.insert(e.members, { kind, 0 })
                    end
                end
                table.insert(L.ENC, e)
                packs += 1
            elseif m[1] == "exit" then
                local e: any = { area = n, x = x, z = mz, members = { { boss, 3 } }, name = D.MOB[boss].boss,
                                 slot = a.slot }
                for _ = 1, 4 do table.insert(e.members, { minion, 0 }) end
                table.insert(L.ENC, e)
            elseif m[1] == "loot" then
                table.insert(L.CHESTS, { x = x, z = mz, level = level, area = n })
                core.set_block(x, GROUND, mz, B.coffer)
                chests += 1
            elseif m[1] == "trigger" then
                local pk = if zone == 1 then { "barrel", "barrel", "crate" } else { "barrel", "crate", "urn", "urn" }
                table.insert(L.PROPS, { x = x, z = mz, area = n,
                                        kind = "arpg_core:" .. pk[1 + math.floor(hash(x, mz, 120 + k) * #pk)] })
                props += 1
            end
        end
        core.log(`arpg_game: lands {z.tag} of zones, area {n} at level {level}: {packs} pack(s), {chests} chest(s), `
            .. `{props} thing(s) to break`)
    end

    -- A site's way out beside where its lands start: a block of rock west of
    -- the start, its hole facing it (mods/keys).
    local function zniche(st: { number }): (number, number, number)
        local x0, z0 = st[1] - 6, st[2]
        for x = x0, x0 + 3 do
            for z = z0 - 2, z0 + 2 do
                for y = GROUND, GROUND + 3 do core.set_block(x, y, z, B.rock) end
            end
        end
        core.set_block(x0 + 2, GROUND, z0, 0)
        core.set_block(x0 + 2, GROUND + 1, z0, 0)
        return x0 + 2, GROUND, z0
    end

    local function arrive(z: ZLands, p: number)
        local st = z.start :: { number }
        level_slot[p] = z.slot
        core.player_place(p, st[1] + 0.5, GROUND, st[2] + 0.5, 1, 0, 0)
        core.player_spawn(p, st[1] + 0.5, GROUND, st[2] + 0.5, true)
        local ex, ey, ez = zniche(st)
        core.event.emit("keys:start", { player = p, slot = z.slot, ex = ex, ey = ey, ez = ez })
        core.notice(p, "Terre nuove, fatte nelle officine. Il loro signore aspetta in fondo.")
    end

    core.event.on("zones:laid", function(ev)
        local z = zl(ev.tag)
        if ev.pieces == 0 then
            zlands[ev.tag] = nil
            if z.kind == "site" then
                site_by_areas({ player = z.player, slot = z.slot, d = z.d, seed = z.seed })
            end
            return
        end
        fill(z, ev.x1, ev.z1, ev.x2, ev.z2)
        if z.kind == "site" and core.player_name(z.player) ~= "" then
            arrive(z, z.player)
        end
    end)

    -- A site's lands: of zones when the arpg has any. Laid once a run: whoever
    -- comes by the same site after is put at its start.
    core.event.on("keys:level", function(ev)
        ev.cancel = true
        local tag = `site {ev.slot}`
        local z = zlands[tag]
        if z ~= nil and z.area ~= nil then
            arrive(z, ev.player)
            return
        end
        if z ~= nil then
            return   -- being laid
        end
        z = zl(tag)
        z.kind, z.player, z.slot, z.d, z.seed = "site", ev.player, ev.slot, ev.d, ev.seed
        local ox, oz = 8192 + (ev.slot % 16) * 2048 + 1024, (ev.slot // 16) * 2048 + 1024
        core.event.emit("zones:lay", { tag = tag, world = "arpg", owner = "", x = ox, y = GROUND - 1, z = oz,
                                       seed = ev.seed, d = ev.d, count = math.min(10, 3 + ev.d) })
    end)


    -- ------------------------------------------------------------- the ground

    -- Boxes of cells the mapgen writes over the floor, by grid cell.
    local BOX: { [number]: { { any } } } = {}
    local function box(x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, b: string)
        local r: { any } = { math.min(x0, x1), math.min(y0, y1), math.min(z0, z1), math.max(x0, x1), math.max(y0, y1),
                    math.max(z0, z1), b }
        local g = L.G
        for i = (r[1] - L.OX + g // 2) // g, (r[4] - L.OX + g // 2) // g do
            for j = (r[3] - L.OZ + g // 2) // g, (r[6] - L.OZ + g // 2) // g do
                local k = cell_key(i, j)
                BOX[k] = BOX[k] or {}
                table.insert(BOX[k], r)
            end
        end
    end
    local G1 = GROUND - 1

    -- The town: a square of flags, the arch, the stalls, houses, the stash, the
    -- waypoint and the gate.
    do
        local tx, tz = L.TX, L.TZ
        box(tx - 7, G1, tz - 7, tx + 7, G1, tz + 7, "flags")
        box(tx - 1, GROUND, tz - 1, tx + 1, GROUND, tz + 1, "cobble")
        box(tx, GROUND + 1, tz, tx, GROUND + 1, tz, "brazier")
        -- The arch (opening 0): a frame in the high ground, a waystone on top.
        box(tx - 1, GROUND, tz - 21, tx - 1, GROUND + 2, tz - 21, "cobble")
        box(tx + 1, GROUND, tz - 21, tx + 1, GROUND + 2, tz - 21, "cobble")
        box(tx, GROUND, tz - 21, tx, GROUND + 1, tz - 21, "air")
        box(tx, GROUND + 2, tz - 21, tx, GROUND + 2, tz - 21, "waystone")
        box(tx - 1, G1, tz - 20, tx + 1, G1, tz - 8, "flags")
        -- The hall round the arch: cobble walls four high, a roof, flags on
        -- its floor, a fire in each long wall, a door south into the town.
        -- Kept too (L.HALL_BOXES): a world made before the hall has it
        -- written in at its next start.
        local h = L.HALL
        local function hb(x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, b: string)
            box(x0, y0, z0, x1, y1, z1, b)
            table.insert(L.HALL_BOXES, { x0, y0, z0, x1, y1, z1, b })
        end
        hb(h[1], GROUND, h[2] + 1, h[1], GROUND + 3, h[4], "cobble")
        hb(h[3], GROUND, h[2] + 1, h[3], GROUND + 3, h[4], "cobble")
        hb(h[1], GROUND, h[4], h[3], GROUND + 3, h[4], "cobble")
        hb(tx - 1, GROUND, h[4], tx + 1, GROUND + 2, h[4], "air")
        hb(h[1] - 1, GROUND + 4, h[2], h[3] + 1, GROUND + 4, h[4] + 1, "roof")
        hb(h[1] + 1, G1, h[2] + 1, h[3] - 1, G1, h[4] - 1, "flags")
        for _, z in { tz - 18, tz - 14 } do
            hb(h[1], GROUND + 2, z, h[1], GROUND + 2, z, "brazier")
            hb(h[3], GROUND + 2, z, h[3], GROUND + 2, z, "brazier")
        end
        -- Stalls: a back of planks, two posts, an awning, a lamp.
        for _, n in L.NPCS do
            if n.kind ~= "guard" then
                -- Behind the merchant on the side away from the camera (it
                -- looks from -x -z), so nothing of it hides them.
                local s = 1
                box(n.x - 2, GROUND, n.z + 3 * s, n.x + 2, GROUND + 1, n.z + 3 * s, "planks")
                box(n.x - 2, GROUND, n.z + s, n.x - 2, GROUND + 2, n.z + s, "planks")
                box(n.x + 2, GROUND, n.z + s, n.x + 2, GROUND + 2, n.z + s, "planks")
                box(n.x - 2, GROUND + 3, n.z + s, n.x + 2, GROUND + 3, n.z + 3 * s, "awning")
                box(n.x, GROUND + 2, n.z + 3 * s, n.x, GROUND + 2, n.z + 3 * s, "brazier")
                box(n.x - 3, G1, n.z - 3, n.x + 3, G1, n.z + 3, "flags")
            end
        end
        -- Houses in the corners, roofed, shut.
        for _, c in { { -17, 12 }, { 11, 12 }, { -17, -17 } } do
            local x0, z0 = tx + c[1], tz + c[2]
            box(x0, GROUND, z0, x0 + 5, GROUND + 2, z0 + 4, "planks")
            box(x0 - 1, GROUND + 3, z0 - 1, x0 + 6, GROUND + 3, z0 + 5, "roof")
            box(x0 + 2, GROUND + 2, z0 - 1, x0 + 3, GROUND + 2, z0 - 1, "brazier")
        end
        box(L.STASH[1], GROUND, L.STASH[2], L.STASH[1], GROUND, L.STASH[2], "stash")
        -- The gate east: pillars with fire either side of the way out.
        for _, s in { -3, 3 } do
            box(tx + 20, GROUND, tz + s, tx + 20, GROUND + 1, tz + s, "cobble")
            box(tx + 20, GROUND + 2, tz + s, tx + 20, GROUND + 2, tz + s, "brazier")
        end
        box(tx + 8, G1, tz - 2, tx + 20, G1, tz + 2, "flags")
    end

    core.event.on("core:world_ready", function()
        if core.storage_get("hall") ~= "1" then
            blocks()
            for _, b in L.HALL_BOXES do
                local id = if b[7] == "air" then 0 else B[b[7]]
                for x = b[1], b[4] do
                    for y = b[2], b[5] do
                        for z = b[3], b[6] do core.set_block(x, y, z, id) end
                    end
                end
            end
            core.storage_set("hall", "1")
        end
    end)

    -- The waypoints: three by three of waystone in the floor.
    for _, w in L.WPS do
        box(w.x - 1, G1, w.z - 1, w.x + 1, G1, w.z + 1, "waystone")
    end
    for _, c in L.CHESTS do
        box(c.x, GROUND, c.z, c.x, GROUND, c.z, "coffer")
    end

    -- What stands about in an area: the waste's broken walls, graves,
    -- braziers and the corners of ruined houses, more fire in the barrows.
    for n, a in L.AREAS do
        if a.kind == "town" or a.kind == "crypt" then
            continue
        end
        local count = math.floor(a.hw * a.hd / 45)
        for k = 1, count do
            local cx = a.cx - a.hw + 4 + math.floor(hash(n, k, 101) * (2 * a.hw - 8))
            local cz = a.cz - a.hd + 4 + math.floor(hash(k, n, 102) * (2 * a.hd - 8))
            -- Not in the ways through the middle, not on a waypoint or a chest.
            if math.abs(cx - a.cx) <= 3 or math.abs(cz - a.cz) <= 3 then
                continue
            end
            local clear = true
            for _, w in L.WPS do
                if math.abs(w.x - cx) < 6 and math.abs(w.z - cz) < 6 then
                    clear = false
                end
            end
            for _, c in L.CHESTS do
                if math.abs(c.x - cx) < 4 and math.abs(c.z - cz) < 4 then
                    clear = false
                end
            end
            if not clear then
                continue
            end
            local what = hash(cx, cz, 5)
            local fire_share = if a.zone == 2 then 0.32 else 0.22
            if what < 0.3 then
                local along = hash(cx, cz, 6) < 0.5
                local len = 3 + math.floor(hash(cx, cz, 7) * 4)
                for i = 0, len - 1 do
                    if hash(cx + i, cz, 8) < 0.2 then
                        continue
                    end
                    local h = 1 + math.floor(hash(cx, cz + i, 9) * (if i > 0 and i < len - 1 then 3 else 2))
                    local x, z = if along then cx + i else cx, if along then cz else cz + i
                    box(x, GROUND, z, x, GROUND + h - 1, z, if hash(x, z, 10) < 0.35 then "mossy" else "cobble")
                end
            elseif what < 0.5 then
                for i = 0, 2 + math.floor(hash(cx, cz, 11) * 2) do
                    box(cx + i * 2, GROUND, cz, cx + i * 2, GROUND, cz, "grave")
                    box(cx + i * 2, G1, cz + 1, cx + i * 2, G1, cz + 1, "dirt")
                end
            elseif what < 0.5 + fire_share then
                box(cx, GROUND, cz, cx, GROUND, cz, "cobble")
                box(cx, GROUND + 1, cz, cx, GROUND + 1, cz, "brazier")
            elseif what < 0.85 then
                for i = 0, 3 do
                    for y = 0, 2 - (i // 2) do
                        box(cx + i, GROUND + y, cz, cx + i, GROUND + y, cz, "cobble")
                        box(cx, GROUND + y, cz + i, cx, GROUND + y, cz + i, "mossy")
                    end
                end
            end
        end
    end

    core.register_mapgen("arpg_game:land", function(ctx)
        blocks()
        for x = ctx.min_x, ctx.max_x do
            for z = ctx.min_z, ctx.max_z do
                core.set_block(x, GROUND - 4, z, B.rock)
                core.set_block(x, GROUND - 3, z, B.rock)
                core.set_block(x, GROUND - 2, z, B.dirt)
                local n = L.at(x, z)
                local a = L.AREAS[n]
                if a == nil then
                    -- The high ground: a cliff's face two high, more than a
                    -- jump and little enough that a body by its foot is not
                    -- hidden from the camera (three hid the nearest two nodes).
                    core.set_block(x, G1, z, B.rock)
                    core.set_block(x, GROUND, z, if hash(x, z, 21) < 0.3 then B.rock else B.cliff)
                    core.set_block(x, GROUND + 1, z, if hash(x // 3, z // 3, 22) < 0.3 then B.moss else B.highland)
                else
                    local top = B.grass
                    local p = hash(x // 4, z // 4, 1)
                    if a.zone == 0 then
                        top = if p < 0.4 then B.dirt else B.grass
                    elseif a.zone == 1 then
                        top = if p < 0.18 then B.dirt elseif p > 0.8 or hash(x, z, 2) < 0.08 then B.moss else B.grass
                    elseif a.zone == 2 then
                        top = if p < 0.35 then B.dirt elseif p > 0.7 then B.moss elseif hash(x, z, 2) < 0.1 then
                              B.rock else B.grass
                    else
                        top = if p < 0.5 then B.cobble else B.mossy
                    end
                    core.set_block(x, G1, z, top)
                end
            end
        end
        local seen = {}
        for _, corner in { { ctx.min_x, ctx.min_z }, { ctx.max_x, ctx.min_z }, { ctx.min_x, ctx.max_z },
                           { ctx.max_x, ctx.max_z } } do
            local list = BOX[cell_key((corner[1] - L.OX + L.G // 2) // L.G, (corner[2] - L.OZ + L.G // 2) // L.G)]
            for _, b in (list or {}) do
                if seen[b] then
                    continue
                end
                seen[b] = true
                local x0, x1 = math.max(b[1], ctx.min_x), math.min(b[4], ctx.max_x)
                local z0, z1 = math.max(b[3], ctx.min_z), math.min(b[6], ctx.max_z)
                local id = if b[7] == "air" then 0 else B[b[7]]
                for x = x0, x1 do
                    for z = z0, z1 do
                        for y = b[2], b[5] do
                            core.set_block(x, y, z, id)
                        end
                    end
                end
            end
        end
    end)

    -- ------------------------------------------------------------ characters

    local function new_state(p: number): PState
        return { name = core.player_name(p), cls = 0, lvl = 1, xp = 0, gold = 0, lpot = 4, mpot = 2, tp = 2,
                 str = 0, dex = 0, vit = 0, ene = 0, sp = 0, kp = 0, ranks = { 0, 0, 0, 0 }, inv = {}, eq = {},
                 stash = {}, wps = 1, mana = 0, next_blow = 0, way_at = 0, way_to = { 0, 0, 0 }, st = {},
                 lreg_acc = 0, ls_acc = 0, ms_acc = 0, evade_until = 0, tp_cool = 0, restock = true, stock = {},
                 zone = -1, dirty = true, factors = "", mats = { 0, 0, 0, 0, 0, 0, 0, 0 }, q = {}, sold = {},
                 idols = table.create(#D.IDOLS, 0),
                 helper = { hired = false, alive = false, life = 0, eq = {}, id = 0, name = "", next_blow = 0, sip_at = 0,
                            act_until = 0, walk_at = 0, hits = {}, dead_at = 0, st = {} } }
    end

    local function pack(list: {any}, n: number): string
        local parts = {}
        for k = 1, n do
            if list[k] then
                table.insert(parts, `{k}/{IT.encode(list[k])}`)
            end
        end
        return table.concat(parts, ",")
    end

    local function unpack_into(list: {any}, text: string)
        if text == "" then
            return
        end
        for _, part in string.split(text, ",") do
            local q = string.split(part, "/")
            local k = tonumber(q[1])
            local it = q[2] and IT.decode(q[2])
            if k and it then
                list[k] = it
            end
        end
    end

    function SV.save(s: PState)
        local r = s.ranks
        core.storage_set(`c:{s.name}`, string.format("%d %d %d %d %d %d %d %d %d %d %d %d %d %d %d %d %d %d", s.cls,
            s.lvl, s.xp, s.gold, s.lpot, s.mpot, s.tp, s.str, s.dex, s.vit, s.ene, s.sp, s.kp, r[1], r[2], r[3], r[4],
            s.wps))
        core.storage_set(`i:{s.name}`, pack(s.inv, D.BAG))
        core.storage_set(`e:{s.name}`, pack(s.eq, 10))
        core.storage_set(`s:{s.name}`, pack(s.stash, D.STASH))
        core.storage_set(`m:{s.name}`, table.concat(s.mats, " "))
        core.storage_set(`d:{s.name}`, table.concat(s.idols, " "))
        local qs = {}
        for g, q in s.q do
            table.insert(qs, `{g}:{q[1]}:{q[2]}:{q[3]}`)
        end
        core.storage_set(`q:{s.name}`, table.concat(qs, ";"))
        local h = s.helper
        core.storage_set(`h:{s.name}`, string.format("%d %d %d %s|%s", if h.hired then 1 else 0, if h.alive then 1 else 0,
                                                     math.floor(h.life), h.name, pack(h.eq, 8)))
        s.dirty = false
    end

    function SV.load(p: number): PState
        local s = new_state(p)
        local n: { number } = {}
        for _, v in string.split(core.storage_get(`c:{s.name}`), " ") do
            table.insert(n, tonumber(v) or 0)
        end
        if #n >= 18 then
            s.cls, s.lvl, s.xp, s.gold, s.lpot, s.mpot, s.tp = n[1], n[2], n[3], n[4], n[5], n[6], n[7]
            s.str, s.dex, s.vit, s.ene, s.sp, s.kp = n[8], n[9], n[10], n[11], n[12], n[13]
            s.ranks = { n[14], n[15], n[16], n[17] }
            s.wps = bit32.bor(n[18], 1)
        end
        unpack_into(s.inv, core.storage_get(`i:{s.name}`))
        unpack_into(s.eq, core.storage_get(`e:{s.name}`))
        unpack_into(s.stash, core.storage_get(`s:{s.name}`))
        for k, v in string.split(core.storage_get(`m:{s.name}`), " ") do
            if D.MAT[k] then s.mats[k] = math.clamp(tonumber(v) or 0, 0, D.POUCH) end
        end
        for k, v in string.split(core.storage_get(`d:{s.name}`), " ") do
            if D.IDOLS[k] then s.idols[k] = math.clamp(tonumber(v) or 0, 0, D.POUCH) end
        end
        for g, i, st, c in string.gmatch(core.storage_get(`q:{s.name}`), "(%a+):(%d+):(%d+):(%d+)") do
            if D.QUESTS[g] then
                s.q[g] = { tonumber(i) :: number, tonumber(st) :: number, tonumber(c) :: number }
            end
        end
        -- The name came after 2026-11-29: a hireling saved before gets one now.
        local hired, alive, life, name, eq = string.match(core.storage_get(`h:{s.name}`), "^(%d) (%d) (%d+) ?(%u*)|(.*)$")
        if hired then
            s.helper.hired, s.helper.alive, s.helper.life = hired == "1", alive == "1", tonumber(life) or 0
            s.helper.name = if name ~= "" then name :: string else D.HELPER_NAMES[math.random(1, #D.HELPER_NAMES)]
            unpack_into(s.helper.eq, eq or "")
        end
        return s
    end

    -- Everything a character is with what they wear: life, mana, damage,
    -- defence and the rest, told to the engine (life, how they walk and what
    -- a blow takes off) and to their machine.
    function SV.recompute(p: number, s: PState)
        local c = D.CLASS[s.cls]
        local t: { [string]: any } = { str = s.str, dex = s.dex, vit = s.vit, ene = s.ene }
        local def = 0
        local w = s.eq[1]
        local sets: { [number]: number } = {}
        for k = 1, 10 do
            local it = s.eq[k]
            if it then
                for st, v in IT.stats(it) do
                    if st ~= "ed" and st ~= "edef" and st ~= "maxd" and st ~= "def" then
                        t[st] = (t[st] or 0) + v
                    end
                end
                local _, _, d = IT.base_numbers(it)
                def += d
                if it.r == 4 then
                    sets[it.x // 10] = (sets[it.x // 10] or 0) + 1
                end
            end
        end
        for set, count in sets do
            for k, v in (if count >= 2 then D.SET[set].two else {}) do
                t[k] = (t[k] or 0) + v
            end
            for k, v in (if count >= 3 then D.SET[set].three else {}) do
                t[k] = (t[k] or 0) + v
            end
        end
        if c then
            t.str += c.str
            t.dex += c.dex
            t.vit += c.vit
            t.ene += c.ene
        end
        local st = t
        st.def = def + st.dex // 4
        st.bow = w ~= nil and D.BASES[w.b].cat == "bow"
        local dmin, dmax = 1, 3
        st.spd = 1
        if w then
            dmin, dmax = IT.base_numbers(w)
            st.spd = D.BASES[w.b].spd
        end
        local m = 1 + (if st.bow then st.dex else st.str) / 100
        st.dmin = math.max(1, math.floor(dmin * m))
        st.dmax = math.max(st.dmin, math.floor(dmax * m))
        if c then
            st.life = math.floor(c.life + s.lvl * c.lpl + st.vit * c.lpv + (st.life or 0))
            st.mana = math.floor(c.mana + s.lvl * c.mpl + st.ene * c.mpe + (st.mana or 0))
        else
            st.life, st.mana = 40, 10
        end
        st.life = math.clamp(st.life, 1, 1000)
        for _, k in { "ias", "frw", "ls", "ms", "lreg", "mreg", "mf", "gf", "dr", "sk", "fire", "crit" } do
            st[k] = st[k] or 0
        end
        st.dr = math.min(st.dr, 50)
        s.st = st
        core.player_max_health(p, st.life)
        for k = 1, 10 do
            D.wear(p, k, s.eq[k])
        end
        s.mana = math.min(s.mana, st.mana)
        s.factors = ""   -- told again on the next tick
        tell(p, string.format("sh %d %d %d %d %d %d %d %d %d %d %d %d %d %d %d %d %d %d", st.str, st.dex, st.vit,
             st.ene, st.dmin, st.dmax, st.def, st.ias, st.frw, st.ls, st.mf, st.gf, st.dr, st.sk, st.crit, st.fire,
             st.life, st.mana))
        tell(p, `sk {s.ranks[1]} {s.ranks[2]} {s.ranks[3]} {s.ranks[4]} {st.sk}`)
    end

    function SV.stat_line(p: number, s: PState): string
        return string.format("st %d %d %d %d %d %d %d %d %d %d %d %d %d %d", core.health(p),
                             (s.st.life or 20) :: number, math.floor(s.mana), (s.st.mana or 10) :: number, s.xp,
                             D.next_xp(s.lvl), s.lvl, s.gold, s.lpot, s.mpot, s.tp, s.cls, s.sp, s.kp)
    end

    function SV.send_list(p: number, what: string, list: { [number]: Item }, n: number)
        for k = 1, n do
            tell(p, if list[k] then `{what} {k} {IT.encode(list[k])}` else `{what} {k}`)
        end
    end

    function SV.msg(p: number, text: string)
        tell(p, "msg " .. text)
    end

    -- ------------------------------------------------------------- rolling

    -- An item that dropped at `level`: its base, its rarity (better with magic
    -- find), its affixes. `only` keeps to bases of one kind group ("J" jewels).
    function SV.roll(level: number, mf: number, only: string?, floor_rarity: number?): Item
        local bases: { number } = {}
        for i, b in D.BASES do
            if b.lvl <= level + 1 and (only == nil or string.find(only, D.CAT[b.cat].g, 1, true)) then
                table.insert(bases, i)
            end
        end
        local bi = bases[math.random(1, #bases)]
        local b = D.BASES[bi]
        local m = 1 + mf / 100
        local u = math.random()
        local r = 0
        if u < 0.012 * m then
            r = 3
        elseif u < 0.03 * m then
            r = 4
        elseif u < 0.1 * m then
            r = 2
        elseif u < 0.38 * m then
            r = 1
        end
        r = math.max(r, floor_rarity or 0)
        local it: Item = { b = bi, r = r, l = level, x = 0, a = {} }
        if r == 3 then
            local pool: { number } = {}
            for k, uq in D.UNIQUE do
                if (uq.lvl :: number) <= level + 2 then
                    table.insert(pool, k)
                end
            end
            if #pool == 0 then
                it.r, r = 2, 2
            else
                it.x = pool[math.random(1, #pool)]
                it.b = D.BASE_OF[D.UNIQUE[it.x].base]
                return it
            end
        end
        if r == 4 then
            local set = math.random(1, #D.SET)
            local piece = math.random(1, 3)
            it.x = set * 10 + piece
            it.b = D.BASE_OF[D.SET[set].items[piece].base]
            return it
        end
        local cat = b.cat
        if r == 0 and (cat == "ring" or cat == "amulet") then
            it.r, r = 1, 1
        end
        if r == 0 then
            return it
        end
        local want_pre, want_suf
        if r == 1 then
            local k = math.random()
            want_pre, want_suf = (if k < 0.66 then 1 else 0), (if k > 0.33 then 1 else 0)
        else
            local n = math.random(3, 5)
            want_pre = math.random(math.max(1, n - 3), math.min(3, n - 1))
            want_suf = n - want_pre
            it.x = math.random(0, 255)
        end
        local g = D.CAT[cat].g
        local used: { [string]: boolean } = {}
        for _, pre in { true, false } do
            local want = if pre then want_pre else want_suf
            for _ = 1, want do
                local pool: { number } = {}
                for i, a in D.AFFIX do
                    if a.pre == pre and a.lvl <= level and string.find(a.g, g, 1, true) and not used[a.stat] and
                       (a.only == nil or a.only == cat) then
                        table.insert(pool, i)
                    end
                end
                if #pool > 0 then
                    local i = pool[math.random(1, #pool)]
                    used[D.AFFIX[i].stat] = true
                    table.insert(it.a, { i, math.random(D.AFFIX[i].min, D.AFFIX[i].max) })
                end
            end
        end
        if #it.a == 0 then
            it.r = 0
        end
        return it
    end

    -- ------------------------------------------------------------- the ground

    function SV.drop(code: string, x: number, y: number, z: number)
        local id = SV.next_id
        SV.next_id += 1
        -- On the floor under where it fell: what a flying imp drops fell from
        -- a node or two up, and was left in the air, out of reach of the feet
        -- that walk over potions and gold to take them.
        local function floor_under(fx: number, fz: number): number
            local _, _, _, down = core.raycast(fx, y + 0.5, fz, 0, -1, 0, 12)
            return if down then math.floor(y + 0.5 - down + 0.5) else math.floor(y + 0.5)
        end
        -- Scattered round where it fell, but only where a body can stand and
        -- nothing stands between: thrown blindly, things landed inside a
        -- corridor's wall or past it, and a quest's item could not be taken
        -- (2026-11-29). Eight tries, then where it fell.
        local fx, fy, fz = x, floor_under(x, z), z
        for _ = 1, 8 do
            local a = math.random() * 2 * math.pi
            local d = 0.4 + math.random() * 1.1
            local cx, cz = math.cos(a), math.sin(a)
            local tx, tz = x + cx * d, z + cz * d
            local _, _, _, wall = core.raycast(x, y + 0.5, z, cx, 0, cz, d + 0.3)
            if wall == nil then
                local ty = floor_under(tx, tz)
                if SV.standable(tx, ty, tz) then
                    fx, fy, fz = tx, ty, tz
                    break
                end
            end
        end
        x, y, z = fx, fy, fz
        SV.ground[id] = { code = code, x = x, y = y, z = z }
        tell(0, string.format("gi %d %.2f %d %.2f %s", id, x, y, z, code))
        local loose = IT.loose(code)
        local fell = if loose == nil then IT.decode(code) else nil
        SV.sfx(if loose == "gold" then "drop_gold" elseif fell and fell.r >= 3 then "drop_unique" else "drop_item",
               x, y, z)
    end

    function SV.drop_item(it: Item, x: number, y: number, z: number)
        SV.drop(IT.encode(it), x, y, z)
    end

    -- What a death leaves: experience to all near, then gold, potions,
    -- globes and items by how great it was.
    function SV.reward(p: number, info: MobInfo, x: number, y: number, z: number)
        local mob = D.MOB[info.kind] or D.MOB["arpg_core:zombie"]
        local xp = math.floor(mob.xp * info.lvl * D.RANK[info.rank].xp * (if info.rank == 3 then 8 else 1))
        local mf, gf = 0, 0
        for q, s in SV.players do
            local qx, _, qz = core.player_pos(q)
            if qx and s.cls > 0 and (qx - x) ^ 2 + (qz - z) ^ 2 < 1600 then
                SV.give_xp(q, s, xp)
                if q == p then
                    mf, gf = s.st.mf or 0, s.st.gf or 0
                end
            end
        end
        -- Materials: what its kind leaves now and then, a ruby from the
        -- strong, and from a lord its own every time.
        for _, md in (D.MAT_DROP[info.kind] or {}) do
            if math.random() < md[2] then SV.drop(`%{md[1]}`, x, y, z) end
        end
        if info.rank == 1 and math.random() < 0.25 or info.rank == 2 and math.random() < 0.5 then
            SV.drop("%5", x, y, z)
        end
        if info.rank == 2 and math.random() < 0.2 then SV.drop("%6", x, y, z) end
        if info.rank == 1 and info.kind == "arpg_core:imp" and math.random() < 0.15 then SV.drop("%8", x, y, z) end
        for _, md in (D.MAT_BOSS[info.kind] or {}) do
            for _ = 1, md[2] do SV.drop(`%{md[1]}`, x, y, z) end
        end
        if not mob.prop then
            for q, s in SV.players do
                local qx, _, qz = core.player_pos(q)
                if qx and s.cls > 0 and (qx - x) ^ 2 + (qz - z) ^ 2 < 1600 then
                    SV.quest_kill(q, s, info)
                end
            end
        end
        local items = ({ [0] = 0, 1, 1, 3 })[info.rank]
        local chance = ({ [0] = 0.12, 0.6, 1, 1 })[info.rank]
        if math.random() < chance then
            for k = 1, items do
                SV.drop_item(SV.roll(info.lvl, mf, nil, if info.rank >= 2 and k == 1 then 1 else 0), x, y, z)
            end
        end
        if info.rank == 3 then
            SV.drop_item(SV.roll(info.lvl + 1, mf + 200, nil, 2), x, y, z)
        end
        if math.random() < 0.45 + 0.2 * info.rank then
            SV.drop(`${math.floor(math.random(2, 6) * info.lvl * (1 + info.rank) * (1 + gf / 100))}`, x, y, z)
        end
        local r = math.random()
        if r < 0.05 then
            SV.drop("!l", x, y, z)
        elseif r < 0.09 then
            SV.drop("!m", x, y, z)
        elseif r < 0.11 then
            SV.drop("!t", x, y, z)
        elseif r < 0.26 then
            SV.drop("@l", x, y, z)
        elseif r < 0.4 then
            SV.drop("@m", x, y, z)
        end
    end

    function SV.give_xp(p: number, s: PState, n: number)
        if s.lvl >= D.MAX_LEVEL then
            return
        end
        s.xp += n
        while s.xp >= D.next_xp(s.lvl) and s.lvl < D.MAX_LEVEL do
            s.xp -= D.next_xp(s.lvl)
            s.lvl += 1
            s.sp += 5
            s.kp += 1
            SV.recompute(p, s)
            core.heal(p, 1000)
            s.mana = s.st.mana
            tell(p, `level {s.lvl}`)
            SV.sfx_on(p, "levelup")
        end
        s.dirty = true
    end

    -- ------------------------------------------------------------ creatures

    -- What this file knows of a creature: its kind, level, rank, name and real
    -- life. One it did not spawn (arpg_crypt's, which says so) or never heard
    -- of is taken for a zombie of the place it stands in.
    function SV.info(id: number): MobInfo?
        local info = SV.mobs[id]
        if info then
            return info
        end
        local x, y, z = core.mob_pos(id)
        if x == nil then
            return nil
        end
        info = SV.new_info("arpg_core:zombie", L.level_at(x, y, z), 0)
        SV.mobs[id] = info
        return info
    end

    function SV.new_info(kind: string, lvl: number, rank: number, name: string?): MobInfo
        local mob = D.MOB[kind] or D.MOB["arpg_core:zombie"]
        local real = math.max(1, math.floor(mob.hp * D.hp_mult(lvl) * D.RANK[rank].hp))
        local shown = name
        if shown == nil then
            shown = mob.boss or (mob.names :: { string })[D.tier(lvl)]
            if rank == 1 then
                shown = "CHAMPION " .. shown
            end
        end
        return { kind = kind, lvl = lvl, rank = if mob.boss then 3 else rank, real = real, taken = 0,
                 name = shown :: string }
    end

    -- arpg_crypt says what it spawns, so its dead are known by kind.
    core.event.define("arpg:spawned", {
        fields = { id = "number", kind = "string" },
        cancellable = false,
    })
    core.event.on("arpg:spawned", function(ev)
        local x, y, z = core.mob_pos(ev.id)
        if x ~= nil then
            local lvl = L.level_at(x, y, z)
            SV.mobs[ev.id] = SV.new_info(ev.kind, lvl, 0)
            core.mob_blow_every(ev.id, D.blow_every(lvl))
        end
    end)

    -- A blow of `dmg` real points from player p: the share of the creature's
    -- thousand it is, life and mana stolen, and the reward if it died.
    function SV.deal(p: number, s: PState, id: number, dmg: number, fx: number, fz: number, steal: boolean): boolean
        if SV.npc[id] or SV.helpers[id] then
            return false
        end
        local info = SV.info(id)
        if info == nil then
            return false
        end
        local x, y, z = core.mob_pos(id)
        if x == nil then
            return false
        end
        if s.st.crit > 0 and math.random(1, 100) <= s.st.crit then
            dmg *= 2
        end
        dmg = math.max(1, math.floor(dmg + 0.5))
        local units = math.max(1, math.floor(dmg * D.UNITS / info.real + 0.5))
        -- Champions, named ones and lords stand their ground: struck from
        -- where they stand, they are not pushed. Knocked back by every blow, a
        -- lord never came within its own reach of a warrior.
        if info.rank > 0 or SV.props[id] then
            fx, fz = x, z
        end
        local r = core.mob_hurt(id, units, fx, fz)
        if r == 0 then
            return false
        end
        info.taken += dmg
        s.last_hit = id
        if steal then
            s.ls_acc += dmg * s.st.ls / 100
            s.ms_acc += dmg * s.st.ms / 100
            if s.ls_acc >= 1 then
                core.heal(p, math.floor(s.ls_acc))
                s.ls_acc -= math.floor(s.ls_acc)
            end
            if s.ms_acc >= 1 then
                s.mana = math.min(s.st.mana, s.mana + math.floor(s.ms_acc))
                s.ms_acc -= math.floor(s.ms_acc)
            end
        end
        if r == 2 then
            SV.killed[id] = true
            -- Its number goes to whoever comes next: whoever steps out of a barrel is not the barrel (2026-12-31).
            for _, q in SV.players do
                if q.last_hit == id then q.last_hit = nil end
                if q.target == id then q.target, q.pending = nil, nil end
            end
            if SV.props[id] then IDOLS.barrel.broken(p, SV.props[id]) end
            SV.reward(p, info, x, y, z)
        end
        return true
    end

    IDOLS.barrel.ready = function(p: number): boolean       -- in the hall they arrive in, nobody is asked: out into the town
        local x, _, z = core.player_pos(p)
        if SV.players[p] and SV.players[p].cls ~= 0 then return true end
        if x and z and (x - L.SPAWN[1]) ^ 2 + (z - L.SPAWN[3]) ^ 2 > 16 then core.player_place(p, L.SPAWN[1], L.SPAWN[2], L.SPAWN[3], 0, 0, 1) end
        return false
    end
    IDOLS.barrel.breaks = function(p: number, id: number)
        local s = SV.players[p]
        local x, _, z = core.mob_pos(id)
        if s and x then SV.deal(p, s, id, 1000, x, z, false) end
    end

    -- Every creature within r of a point, but the town's people.
    function SV.around(x: number, y: number, z: number, r: number): {number}
        local out = {}
        for _, id in core.mob_ids(x, y, z, r) do
            if not SV.npc[id] then
                table.insert(out, id)
            end
        end
        for id in SV.props do
            local px, py, pz = core.mob_pos(id)
            if px and (px - x) ^ 2 + (py - y) ^ 2 + (pz - z) ^ 2 <= r * r then
                table.insert(out, id)
            end
        end
        return out
    end

    function SV.weapon_hit(s: PState): number
        return math.random(s.st.dmin, s.st.dmax) + s.st.fire
    end

    -- The creature a ray under the cursor meets first, by id, and where its
    -- feet are; or nil: the nearest along the ray of those whose middle passes
    -- within 0.9 of it. `npc` takes the town's people as well (workers, which
    -- core.mob_ids does not list).
    function SV.mob_on_ray(o: {number}, d: {number}, around: {number}, npc: boolean): (number?, {number}?)
        local best, best_at, best_t = nil, nil, math.huge
        local ids = core.mob_ids(around[1], around[2], around[3], 40)
        for id in SV.props do
            table.insert(ids, id)
        end
        if npc then
            for id in SV.npc do
                table.insert(ids, id)
            end
        end
        for _, id in ids do
            local x, y, z = core.mob_pos(id)
            if x ~= nil then
                local cx, cy, cz = x - o[1], y + 0.9 - o[2], z - o[3]
                local t = cx * d[1] + cy * d[2] + cz * d[3]
                if t > 0 and cx * cx + cy * cy + cz * cz - t * t < 0.81 and t < best_t then
                    best, best_at, best_t = id, { x, y, z }, t
                end
            end
        end
        return best, best_at
    end

    -- `feet`: the player's, for the walls core.view_cut thins in front of them.
    function SV.ground_on_ray(o: {number}, d: {number}, feet: {number}?): {number}?
        local dist = ray_past_cut(o, d, feet, 120)
        if dist == nil then
            return nil
        end
        return { o[1] + d[1] * dist, o[2] + d[2] * dist, o[3] + d[3] * dist }
    end

    -- A ray as the client sends it: six numbers after the first word, d of
    -- length 1. Nil for anything else.
    function SV.read_ray(w: {string}, from: number): ({number}?, {number}?)
        local n: { number } = {}
        for i = from, from + 5 do
            n[#n + 1] = tonumber(w[i])
            if n[#n] == nil or n[#n] ~= n[#n] then
                return nil, nil
            end
        end
        local l = math.sqrt(n[4] * n[4] + n[5] * n[5] + n[6] * n[6])
        if l < 0.5 then
            return nil, nil
        end
        return { n[1], n[2], n[3] }, { n[4] / l, n[5] / l, n[6] / l }
    end

    -- Somewhere a body can stand: open ground, two clear above.
    function SV.standable(x: number, y: number, z: number): boolean
        x, y, z = math.floor(x), math.floor(y + 0.5), math.floor(z)
        return L.at(x, z) ~= 0 and core.get_block(x, y, z) == 0 and core.get_block(x, y + 1, z) == 0 and
               core.get_block(x, y - 1, z) ~= 0
    end

    -- ------------------------------------------------------------ projectiles

    -- An arrow or a fireball: from the chest, flat, `speed` along x z, until
    -- it meets a wall, a creature (a piercing one goes on) or its time.
    function SV.shoot(p: number, kind: string, x: number, y: number, z: number, dx: number, dz: number,
                      speed: number, life: number, dmg: number, opts: { [string]: any }?)
        local l = math.sqrt(dx * dx + dz * dz)
        if l < 0.01 then
            return
        end
        local id = SV.next_id
        SV.next_id += 1
        local b: Proj = { id = id, kind = kind, owner = p, x = x + dx / l * 0.6, y = y, z = z + dz / l * 0.6,
                    vx = dx / l * speed, vz = dz / l * speed, t = 0, life = life, dmg = dmg, hit = {},
                    pierce = opts and opts.pierce, burst = opts and opts.burst }
        table.insert(SV.proj, b)
        tell(0, string.format("pj %d %s %.2f %.2f %.2f %.2f %.2f", id, kind, b.x, b.y, b.z, b.vx, b.vz))
        SV.sfx(if kind == "arrow" then "bow" else "fire_cast", b.x, b.y, b.z)
    end

    function SV.burst(p: number, s: PState, x: number, y: number, z: number, r: number, dmg: number)
        for _, id in SV.around(x, y - CHEST, z, r) do
            SV.deal(p, s, id, dmg, x, z, false)
        end
    end

    function SV.step_proj(dt: number)
        for i = #SV.proj, 1, -1 do
            local b = SV.proj[i]
            local s = SV.players[b.owner]
            b.t += dt
            local speed = math.sqrt(b.vx * b.vx + b.vz * b.vz)
            local _, _, _, wall = core.raycast(b.x, b.y, b.z, b.vx / speed, 0, b.vz / speed, speed * dt)
            local done = wall ~= nil or b.t > b.life or s == nil
            if wall ~= nil then
                b.x += b.vx / speed * wall
                b.z += b.vz / speed * wall
            end
            if not done then
                for _, id in SV.around(b.x, b.y - CHEST, b.z, 1.2) do
                    if not b.hit[id] then
                        b.hit[id] = true
                        if b.burst == nil then
                            SV.deal(b.owner, s :: PState, id, b.dmg, b.x, b.z, b.kind == "arrow")
                        end
                        if not b.pierce then
                            done = true
                            break
                        end
                    end
                end
            end
            if done then
                table.remove(SV.proj, i)
                if b.burst and s then
                    SV.burst(b.owner, s, b.x, b.y, b.z, b.burst, b.dmg)
                end
                SV.sfx(if b.kind == "arrow" and not b.burst then "arrow_hit" else "fire_burst", b.x, b.y, b.z)
                tell(0, string.format("pp %d %.2f %.2f %.2f %s", b.id, b.x, b.y, b.z,
                                      if b.burst then "burst" else b.kind))
            else
                b.x += b.vx * dt
                b.z += b.vz * dt
            end
        end
    end

    -- ---------------------------------------------------------------- skills

    local function rank_of(s: PState, n: number): number
        return if s.ranks[n] > 0 then s.ranks[n] + s.st.sk else 0
    end

    local function spell_mult(s: PState, n: number, per: number): number
        return (1 + per * (rank_of(s, n) - 1)) * (1 + 0.03 * s.lvl)
    end

    -- A clip for everybody to see the body play, and for its own machine, until
    -- it has played once (D.CLIP); then the walk and the idle again.
    function SV.anim(p: number, s: PState, clip: string)
        core.player_clip(p, clip)
        s.clip_until = clock + D.CLIP[clip]
        tell(p, `anim {clip} {D.CLIP[clip]}`)
    end

    -- A melee skill or the plain blow, on the creature in reach.
    function SV.strike(p: number, s: PState, id: number, n: number?)
        local px, _, pz = core.player_pos(p)
        local x, y, z = core.mob_pos(id)
        if px == nil or x == nil then
            return
        end
        local hit = SV.weapon_hit(s)
        local w = s.eq[1] and D.BASES[s.eq[1].b]
        SV.anim(p, s, if n == 1 and s.cls == 1 then "sword_overhead"
                      elseif w and w.cat == "dagger" then "dagger_stab" else "sword_slash")
        if n == 1 and s.cls == 1 then
            hit *= 1.5 + 0.15 * (rank_of(s, 1) - 1)
            tell(0, string.format("fx bash %.2f %.2f %.2f", x, y + CHEST, z))
            SV.sfx("bash", x, y + CHEST, z)
        else
            tell(0, string.format("fx slash %.2f %.2f %.2f", x, y + CHEST, z))
            SV.sfx("slash", x, y + CHEST, z)
        end
        -- A warrior's swing carries on into whatever stands by the one struck.
        if s.cls == 1 then
            for _, other in SV.around(x, y, z, D.CLEAVE_R) do
                if other ~= id then
                    SV.deal(p, s, other, hit * D.CLEAVE_SHARE, px, pz, true)
                end
            end
        end
        SV.deal(p, s, id, hit, px, pz, true)
    end

    -- An arrow at a point, as the plain shot or a hunter's skill.
    function SV.loose(p: number, s: PState, at: {number}, n: number?)
        local px, py, pz = core.player_pos(p)
        if px == nil then
            return false
        end
        local dx, dz = at[1] - px, at[3] - pz
        local base = SV.weapon_hit(s)
        SV.anim(p, s, "bow_shoot")
        if n == nil then
            SV.shoot(p, "arrow", px, py + CHEST + 0.3, pz, dx, dz, 24, 0.75, base)
        elseif n == 1 then
            SV.shoot(p, "arrow", px, py + CHEST + 0.3, pz, dx, dz, 28, 0.8, base * (1.5 + 0.2 * (rank_of(s, 1) - 1)),
                     { pierce = true })
        elseif n == 2 then
            local count = math.min(9, 3 + rank_of(s, 2) // 2)
            local a0 = math.atan2(dz, dx)
            for k = 0, count - 1 do
                local a = a0 + (k - (count - 1) / 2) * 0.14
                SV.shoot(p, "arrow", px, py + CHEST + 0.3, pz, math.cos(a), math.sin(a), 24, 0.7, base * 0.75)
            end
        elseif n == 3 then
            SV.shoot(p, "fire", px, py + CHEST + 0.3, pz, dx, dz, 22, 0.8,
                     base * (1 + 0.2 * (rank_of(s, 3) - 1)) + 4, { burst = 2.5 })
        end
        return true
    end

    -- Where a leap, a teleport or an evade lands: the point, or nil.
    local function landing(s: PState, at: {number}, px: number, py: number, pz: number, far: number): {number}?
        local x, z = math.floor(at[1]), math.floor(at[3])
        local y = math.floor(at[2] + 0.5)
        if (x + 0.5 - px) ^ 2 + (z + 0.5 - pz) ^ 2 > far * far or not SV.standable(x, y, z) then
            return nil
        end
        return { x + 0.5, y, z + 0.5 }
    end

    function SV.cast(p: number, s: PState, n: number, o: {number}, d: {number})
        local c = D.CLASS[s.cls]
        local px, py, pz = core.player_pos(p)
        if c == nil or px == nil or c.skills[n] == nil then
            return
        end
        local sk = c.skills[n]
        if s.zone == 0 then
            SV.msg(p, "NOT IN TOWN")
            return
        end
        if s.ranks[n] == 0 then
            SV.msg(p, if s.lvl < sk.lvl then `{sk.name} NEEDS LEVEL {sk.lvl}` else `{sk.name}: SPEND A SKILL POINT (K)`)
            return
        end
        if s.mana < sk.cost then
            tell(p, "nomana")
            SV.sfx_on(p, "nomana")
            return
        end
        local id, mob = SV.mob_on_ray(o, d, { px, py, pz }, false)
        local at = if mob then { mob[1], mob[2] + CHEST, mob[3] } else SV.ground_on_ray(o, d, { px, py, pz })
        local ok = false
        local key = c.key
        if key == "warrior" then
            if n == 1 then
                -- Walked up to, and struck in reach (step_target).
                if id == nil then
                    return
                end
                s.target, s.pending = id, 1
                s.way_at = 0
                return
            elseif n == 2 then
                local hit = SV.weapon_hit(s) * (0.8 + 0.12 * (rank_of(s, 2) - 1))
                for _, m in SV.around(px, py, pz, 3.2) do
                    SV.deal(p, s, m, hit, px, pz, true)
                end
                tell(0, string.format("fx cleave %.2f %.2f %.2f", px, py, pz))
                SV.sfx("whirl", px, py, pz)
                SV.anim(p, s, "spin_slash")
                ok = true
            elseif n == 3 then
                local hit = SV.weapon_hit(s) * (0.6 + 0.1 * (rank_of(s, 3) - 1))
                for _, m in SV.around(px, py, pz, 7) do
                    SV.deal(p, s, m, hit, px, pz, false)
                end
                core.slow_mobs(px, py, pz, 7, 0.5, 4)
                tell(0, string.format("fx cry %.2f %.2f %.2f", px, py, pz))
                SV.sfx("war_cry", px, py, pz)
                SV.anim(p, s, "war_cry")
                ok = true
            elseif n == 4 and at and s.leap == nil then
                local to = landing(s, at, px, py, pz, 12)
                if to then
                    -- Thrown along an arc that comes down there (arpg_core's gravity,
                    -- 25), not put there: the body flies and its client draws it
                    -- flying. Long enough in the air for no axis to pass the 16
                    -- a launch may give; the blow falls where it lands (step_leap).
                    local dx, dy, dz = to[1] - px, to[2] - py, to[3] - pz
                    local t = math.max(0.45, math.sqrt(dx * dx + dz * dz) / 15)
                    local vy = dy / t + 12.5 * t
                    local hit = SV.weapon_hit(s) * (1 + 0.15 * (rank_of(s, 4) - 1))
                    if vy <= 16 and core.player_launch(p, dx / t, vy, dz / t, t + 0.5) then
                        s.leap = { at = clock + t, hit = hit }
                        tell(0, string.format("fx leap %.2f %.2f %.2f", px, py, pz))
                        SV.sfx("leap", px, py, pz)
                        SV.anim(p, s, "leap")
                    else   -- too steep a rise to throw: put there, as before
                        core.player_place(p, to[1], to[2], to[3])
                        s.leap = { at = clock, hit = hit }
                        tell(0, string.format("fx leap %.2f %.2f %.2f", px, py, pz))
                        SV.sfx("leap", px, py, pz)
                    end
                    s.target = nil
                    ok = true
                end
            end
        elseif key == "sorcerer" then
            if n == 1 and at then
                SV.shoot(p, "fire", px, py + CHEST + 0.3, pz, at[1] - px, at[3] - pz, 16, 1.6,
                         (math.random(4, 8) + SV.weapon_hit(s) * 0.5) * spell_mult(s, 1, 0.2), { burst = 2.5 })
                SV.anim(p, s, "staff_cast")
                ok = true
            elseif n == 2 then
                SV.burst(p, s, px, py + CHEST, pz, 6, math.random(6, 10) * spell_mult(s, 2, 0.3))
                core.slow_mobs(px, py, pz, 6, 0.4, 4)
                tell(0, string.format("fx nova %.2f %.2f %.2f", px, py, pz))
                SV.sfx("nova", px, py, pz)
                SV.anim(p, s, "cast_nova")
                ok = true
            elseif n == 3 and at then
                local first = SV.around(at[1], at[2], at[3], 3)
                local fx, fy, fz = px, py + CHEST + 0.3, pz
                SV.anim(p, s, "staff_cast")
                if #first == 0 then
                    tell(0, string.format("zap %.2f %.2f %.2f %.2f %.2f %.2f", fx, fy, fz, at[1], at[2] + 0.2, at[3]))
                    SV.sfx("zap", at[1], at[2] + 0.2, at[3])
                else
                    local struck = {}
                    local cur: number? = first[1]
                    for _ = 1, 5 + rank_of(s, 3) // 4 do
                        local mx, my, mz = core.mob_pos(cur :: number)
                        if mx == nil then
                            break
                        end
                        struck[cur :: number] = true
                        SV.deal(p, s, cur :: number, math.random(4, 24) * spell_mult(s, 3, 0.3), fx, fz, false)
                        tell(0, string.format("zap %.2f %.2f %.2f %.2f %.2f %.2f", fx, fy, fz, mx, my + CHEST, mz))
                        SV.sfx("zap", mx, my + CHEST, mz)
                        fx, fy, fz = mx, my + CHEST, mz
                        cur = nil
                        for _, other in SV.around(mx, my, mz, 9) do
                            if not struck[other] then
                                cur = other
                                break
                            end
                        end
                        if cur == nil then
                            break
                        end
                    end
                end
                ok = true
            elseif n == 4 and at then
                local to = landing(s, at, px, py, pz, 25)
                if to then
                    core.player_place(p, to[1], to[2], to[3])
                    SV.anim(p, s, "cast_nova")
                    tell(0, string.format("fx blink %.2f %.2f %.2f %.2f %.2f %.2f", px, py, pz, to[1], to[2], to[3]))
                    SV.sfx("blink", px, py, pz)
                    s.target = nil
                    ok = true
                end
            end
        else
            if n <= 3 then
                if not s.st.bow then
                    SV.msg(p, "NEEDS A BOW")
                    return
                end
                if at then
                    ok = SV.loose(p, s, at, n)
                end
            elseif n == 4 and at then
                -- Along the way to the cursor, as far as 8 and the ground goes.
                local dx, dz = at[1] - px, at[3] - pz
                local l = math.sqrt(dx * dx + dz * dz)
                if l > 0.5 then
                    local far = math.min(8, l)
                    local to = nil
                    for k = 1, math.floor(far * 2) do
                        local x, z = px + dx / l * k * 0.5, pz + dz / l * k * 0.5
                        if not SV.standable(x, py, z) then
                            break
                        end
                        to = { x, py, z }
                    end
                    if to then
                        core.player_place(p, to[1], to[2], to[3])
                        s.evade_until = clock + 1 + 0.15 * rank_of(s, 4)
                        s.factors = ""
                        tell(0, string.format("fx blink %.2f %.2f %.2f %.2f %.2f %.2f", px, py, pz, to[1], to[2], to[3]))
                        SV.sfx("blink", px, py, pz)
                        s.target = nil
                        ok = true
                    end
                end
            end
        end
        if ok then
            s.mana -= sk.cost
            tell(p, SV.stat_line(p, s))
        end
    end

    -- ------------------------------------------------------------ the bag

    local function free_slot(list: { [number]: Item }, n: number): number?
        for k = 1, n do
            if list[k] == nil then
                return k
            end
        end
        return nil
    end

    -- Whether a character can wear it, and the reason when not.
    function SV.can_wear(s: PState, it: Item): string?
        local b = D.BASES[it.b]
        if IT.req(it) > s.lvl then
            return `NEEDS LEVEL {IT.req(it)}`
        end
        if b.cls and b.cls ~= s.cls then
            return `{D.CLASS[b.cls].name} ONLY`
        end
        return nil
    end

    function SV.equip(p: number, s: PState, k: number)
        local it = s.inv[k]
        if it == nil then
            return
        end
        local why = SV.can_wear(s, it)
        if why then
            SV.msg(p, why)
            return
        end
        local slot = D.CAT[D.BASES[it.b].cat].slot
        local to = nil
        for e = 1, 10 do
            if D.EQ[e] == slot and (to == nil or (s.eq[to] ~= nil and s.eq[e] == nil)) then
                to = e
            end
        end
        if to == nil then
            return
        end
        s.inv[k], s.eq[to] = s.eq[to], it
        tell(p, if s.inv[k] then `iv {k} {IT.encode(s.inv[k])}` else `iv {k}`)
        tell(p, `eq {to} {IT.encode(it)}`)
        SV.recompute(p, s)
        s.dirty = true
    end

    function SV.unequip(p: number, s: PState, e: number)
        if s.eq[e] == nil then
            return
        end
        local k = free_slot(s.inv, D.BAG)
        if k == nil then
            SV.msg(p, "THE BAG IS FULL")
            return
        end
        s.inv[k], s.eq[e] = s.eq[e], nil
        tell(p, `iv {k} {IT.encode(s.inv[k])}`)
        tell(p, `eq {e}`)
        SV.recompute(p, s)
        s.dirty = true
    end

    -- Into the bag, or the belt for what goes there; false when full.
    function SV.take(p: number, s: PState, code: string): boolean
        local what, n = IT.loose(code)
        if what == "gold" then
            s.gold += n
            tell(p, `got gold {n}`)
            SV.sfx_on(p, "gold")
            return true
        elseif what == "mat" then
            if s.mats[n] >= D.POUCH then
                return false
            end
            s.mats[n] += 1
            tell(p, `got mat {n}`)
            SV.sfx_on(p, "pickup")
            tell(p, `mt {table.concat(s.mats, " ")}`)
            SV.quest_check(p, s)
            return true
        elseif what == "lpot" or what == "mpot" or what == "tp" then
            if (s :: any)[what] >= D.BELT then
                -- Said once in a while, not every tick it is stood on.
                if clock >= (s.full_said or 0) then
                    s.full_said = clock + 3
                    SV.msg(p, "THE BELT IS FULL")
                end
                return false
            end
            (s :: any)[what] += 1
            tell(p, `got {what}`)
            SV.sfx_on(p, "pickup")
            return true
        elseif what == "life" then
            core.heal(p, math.max(1, math.floor((s.st.life or 20) * 0.15)))
            return true
        elseif what == "mana" then
            s.mana = math.min(s.st.mana or 10, s.mana + (s.st.mana or 10) * 0.2)
            return true
        end
        local it = IT.decode(code)
        local k = free_slot(s.inv, D.BAG)
        if it == nil or k == nil then
            if k == nil then
                SV.msg(p, "THE BAG IS FULL")
            end
            return false
        end
        s.inv[k] = it
        tell(p, `iv {k} {code}`)
        tell(p, `got item {code}`)
        SV.sfx_on(p, "pickup")
        return true
    end

    function SV.pick(p: number, s: PState, id: number)
        local g = SV.ground[id]
        if g and SV.take(p, s, g.code) then
            SV.ground[id] = nil
            tell(0, `gg {id}`)
            tell(p, SV.stat_line(p, s))
            s.dirty = true
        end
    end

    -- ------------------------------------------------------------ merchants

    -- What each one has for this player, made again each time they come back
    -- to town: the smith's arms and armour, the jeweller's rings, amulets and
    -- orbs, the alchemist's potions, scrolls and staves.
    function SV.restock(s: PState)
        local lvl = s.lvl + 2
        s.stock = { smith = {}, jeweler = {}, alchemist = { { code = "!l", price = 25 }, { code = "!m", price = 25 },
                                                            { code = "!t", price = 40 } } }
        for _ = 1, 12 do
            local it = SV.roll(lvl, 0, "WA")
            if it.r > 1 then
                it = SV.roll(lvl, -100, "WA")
            end
            table.insert(s.stock.smith, { code = IT.encode(it), price = IT.value(it) })
        end
        for _ = 1, 8 do
            local it = SV.roll(lvl, 0, "J", 1)
            if it.r > 2 then
                it.r, it.x = 1, 0
            end
            if #it.a == 0 then
                it = SV.roll(lvl, 0, "J", 1)
            end
            if it.r <= 2 then
                table.insert(s.stock.jeweler, { code = IT.encode(it), price = IT.value(it) })
            end
        end
        for _ = 1, 3 do
            local it = SV.roll(lvl, 0, "W", 1)
            local cat = D.BASES[it.b].cat
            if (cat == "staff" or cat == "wand") and it.r <= 2 then
                table.insert(s.stock.alchemist, { code = IT.encode(it), price = IT.value(it) })
            end
        end
        s.restock = false
    end

    function SV.tell_sold(p: number, s: PState)
        tell(p, "bb -")
        for k, w in s.sold do
            tell(p, `bb {k} {w.price} {w.code}`)
        end
    end

    function SV.open_shop(p: number, s: PState, kind: string)
        SV.tell_quest(p, s, kind)
        if kind == "guard" then
            -- No wares: what the warden has to say, his quests, the hireling.
            s.shop = kind
            if s.cls == 1 then
                SV.helper_stats(s)
                SV.tell_helper(p, s)
            end
            tell(p, `shop {kind}`)
            return
        end
        SV.tell_sold(p, s)
        if s.restock then
            SV.restock(s)
        end
        s.shop = kind
        if kind == "alchemist" then
            core.heal(p, 1000)
            s.mana = s.st.mana
            SV.msg(p, "THE ALCHEMIST TENDS YOUR WOUNDS")
        end
        tell(p, `shop {kind}`)
        for k, w in s.stock[kind] do
            tell(p, `sp {k} {w.price} {w.code}`)
        end
    end

    function SV.buy(p: number, s: PState, k: number)
        local w = s.shop and s.stock[s.shop][k]
        if w == nil then
            return
        end
        if s.gold < w.price then
            SV.msg(p, "NOT ENOUGH GOLD")
            return
        end
        local what = IT.loose(w.code)
        if what then
            if (s :: any)[what] >= D.BELT then
                SV.msg(p, "THE BELT IS FULL")
                return
            end
            (s :: any)[what] += 1
        else
            local slot = free_slot(s.inv, D.BAG)
            if slot == nil then
                SV.msg(p, "THE BAG IS FULL")
                return
            end
            s.inv[slot] = IT.decode(w.code)
            tell(p, `iv {slot} {w.code}`)
            table.remove(s.stock[s.shop :: string], k)
            tell(p, `shop {s.shop}`)
            for j, v in s.stock[s.shop :: string] do
                tell(p, `sp {j} {v.price} {v.code}`)
            end
        end
        s.gold -= w.price
        s.dirty = true
        tell(p, SV.stat_line(p, s))
    end

    function SV.sell(p: number, s: PState, k: number)
        local it = s.inv[k]
        if it == nil or s.shop == nil then
            return
        end
        if s.shop == "guard" then
            return
        end
        local price = math.max(1, IT.value(it) // 4)
        s.gold += price
        s.inv[k] = nil
        tell(p, `iv {k}`)
        -- Kept to be bought back at what was paid for it, the last twelve,
        -- until the character leaves the world.
        table.insert(s.sold, 1, { code = IT.encode(it), price = price })
        if #s.sold > 12 then
            table.remove(s.sold)
        end
        SV.tell_sold(p, s)
        SV.msg(p, `SOLD FOR {price} GOLD`)
        s.dirty = true
        tell(p, SV.stat_line(p, s))
    end

    function SV.rebuy(p: number, s: PState, k: number)
        local w = s.sold[k]
        if w == nil or s.shop == nil or s.shop == "guard" then
            return
        end
        if s.gold < w.price then
            SV.msg(p, "NOT ENOUGH GOLD")
            return
        end
        local slot = free_slot(s.inv, D.BAG)
        if slot == nil then
            SV.msg(p, "THE BAG IS FULL")
            return
        end
        s.inv[slot] = IT.decode(w.code)
        tell(p, `iv {slot} {w.code}`)
        table.remove(s.sold, k)
        s.gold -= w.price
        s.dirty = true
        SV.tell_sold(p, s)
        tell(p, SV.stat_line(p, s))
    end

    -- ------------------------------------------------------------ the hireling
    --
    -- A warrior's helper (arpg_core:helper, a worker on the robot's body):
    -- hired at the gate warden, it follows its master, wears what it is handed
    -- (core.mob_wear, its eight squares: no rings) and fights by its weapon --
    -- a blade or a club up close, a bow from afar, a staff or a wand with fire.
    -- The creatures fight players, not it: what stands near it strikes it
    -- here, as their blows would. Under two fifths of its life it drinks one of
    -- its master's life potions. Fallen, it lies down and is gone; the warden
    -- raises it again, at a price, in what it wore.
    SV.helpers = {} :: { [number]: number }   -- its id -> its master
    D.HELPER_HIRE = function(lvl: number): number return 150 + 20 * lvl end
    D.HELPER_RAISE = function(lvl: number): number return 400 + 120 * lvl end
    -- A creature's blow on it, at a zone of the first level (arpg_core's).
    D.MOB_DMG = { ["arpg_core:zombie"] = 3, ["arpg_core:skeleton"] = 2, ["arpg_core:imp"] = 3,
                  ["arpg_core:grave_lord"] = 7, ["arpg_core:ember_wing"] = 8, ["arpg_core:butcher"] = 10,
                  ["arpg_crypt:custode"] = 6 } :: { [string]: number }
    D.MOB_REACH = { ["arpg_core:skeleton"] = 12, ["arpg_core:imp"] = 11, ["arpg_core:ember_wing"] = 12,
                    ["arpg_crypt:custode"] = 12 } :: { [string]: number }

    function SV.helper_stats(s: PState)
        local h = s.helper
        local st: { [string]: any } = { str = 12 + 2 * s.lvl, def = 4 + s.lvl, life = 70 + 12 * s.lvl, dr = 0, ls = 0,
                                        lreg = 0 }
        for _, it in h.eq do
            local add = IT.stats(it)
            st.life += (add.life or 0) + (add.vit or 0) * 2
            st.lreg += add.lreg or 0   -- "replenish life": what it wears heals it as it heals its master
            st.str += add.str or 0
            st.dr += add.dr or 0
            local _, _, d = IT.base_numbers(it)
            st.def += d
        end
        local w = h.eq[1]
        local dmin, dmax = 2, 5
        st.spd, st.kind = 1, "melee"
        if w then
            dmin, dmax = IT.base_numbers(w)
            local cat = D.BASES[w.b].cat
            st.spd = D.BASES[w.b].spd
            st.kind = if cat == "bow" then "bow" elseif cat == "staff" or cat == "wand" then "magic" else "melee"
            st.fire = IT.stats(w).fire or 0
        end
        local m = 1 + st.str / 100
        st.dmin = math.max(1, math.floor(dmin * m))
        st.dmax = math.max(st.dmin, math.floor(dmax * m))
        st.fire = st.fire or 0
        st.dr = math.min(st.dr, 50)
        h.st = st
        h.life = math.min(h.life, st.life)
    end

    function SV.helper_dress(s: PState)
        local h = s.helper
        if h.id == 0 then return end
        for k = 1, 8 do
            local it = h.eq[k]
            local model = 0
            if it then model = core.model_id("arpg_core:gear_" .. D.file(it.b)) end
            core.mob_wear(h.id, k, model, if model ~= 0 and it then D.GEAR_DYE[it.r] or 0 else 0)
        end
    end

    function SV.tell_helper(p: number, s: PState)
        local h = s.helper
        tell(p, string.format("hq %d %d %d %d %d %d %s", if h.hired then 1 else 0, if h.alive then 1 else 0,
                              math.floor(h.life), math.floor(h.st.life or 0), D.HELPER_HIRE(s.lvl), D.HELPER_RAISE(s.lvl),
                              if h.name ~= "" then h.name else "-"))
        for k = 1, 8 do
            tell(p, if h.eq[k] then `he {k} {IT.encode(h.eq[k])}` else `he {k}`)
        end
    end

    function SV.helper_gone(s: PState)
        local h = s.helper
        if h.id ~= 0 then
            SV.helpers[h.id] = nil
            core.mob_remove(h.id)
            h.id = 0
        end
    end

    function SV.helper_command(p: number, s: PState, cmd: string, arg: number)
        local h = s.helper
        if s.cls ~= 1 or s.shop ~= "guard" then return end
        if cmd == "hire" and not h.hired then
            local cost = D.HELPER_HIRE(s.lvl)
            if s.gold < cost then SV.msg(p, "NOT ENOUGH GOLD"); return end
            s.gold -= cost
            h.hired, h.alive = true, true
            h.name = D.HELPER_NAMES[math.random(1, #D.HELPER_NAMES)]
            SV.helper_stats(s)
            h.life = h.st.life
            SV.msg(p, "A HELPER FOLLOWS YOU NOW")
        elseif cmd == "hraise" and h.hired and not h.alive then
            local cost = D.HELPER_RAISE(s.lvl)
            if s.gold < cost then SV.msg(p, "NOT ENOUGH GOLD"); return end
            s.gold -= cost
            h.alive = true
            SV.helper_stats(s)
            h.life = h.st.life
            SV.msg(p, "YOUR HELPER STANDS AGAIN")
        elseif cmd == "hgive" and h.hired then
            local it = s.inv[arg]
            if it == nil then return end
            local slot = D.CAT[D.BASES[it.b].cat].slot
            local e = ({ weapon = 1, off = 2, head = 3, body = 4, hands = 5, feet = 6, waist = 7, neck = 8 })[slot]
            if e == nil then SV.msg(p, "THE HELPER CANNOT WEAR THAT"); return end
            if IT.req(it) > s.lvl then SV.msg(p, "TOO HIGH A LEVEL FOR YOUR HELPER"); return end
            s.inv[arg], h.eq[e] = h.eq[e], it
            tell(p, if s.inv[arg] then `iv {arg} {IT.encode(s.inv[arg])}` else `iv {arg}`)
        elseif cmd == "htake" and h.eq[arg] then
            local k = free_slot(s.inv, D.BAG)
            if k == nil then SV.msg(p, "THE BAG IS FULL"); return end
            s.inv[k], h.eq[arg] = h.eq[arg], nil
            tell(p, `iv {k} {IT.encode(s.inv[k])}`)
        else
            return
        end
        SV.helper_stats(s)
        SV.helper_dress(s)
        s.dirty = true
        SV.tell_helper(p, s)
        tell(p, SV.stat_line(p, s))
    end

    -- Every tick: comes out beside its master, follows, fights, is struck,
    -- drinks, falls.
    function SV.step_helper(p: number, s: PState, dt: number, px: number, py: number, pz: number)
        local h = s.helper
        if not (h.hired and s.cls == 1) then return end
        if not h.alive then
            if h.id ~= 0 and clock >= h.dead_at then SV.helper_gone(s) end
            return
        end
        if h.st.life == nil then SV.helper_stats(s) end
        local mx, my, mz = nil, nil, nil
        if h.id ~= 0 then mx, my, mz = core.mob_pos(h.id) end
        local hx: number, hy: number, hz: number = mx or 0, my or 0, mz or 0
        if h.id == 0 or mx == nil then
            if h.id ~= 0 then SV.helpers[h.id] = nil end
            h.id = core.spawn_mob("arpg_core:helper", px + 1.2, py, pz + 1.2)
            if h.id == 0 then return end
            SV.helpers[h.id] = p
            SV.helper_dress(s)
            hx, hy, hz = px + 1.2, py, pz + 1.2
        end
        -- Left behind (a waypoint, a portal, a floor down): put beside its master.
        if (hx - px) ^ 2 + (hz - pz) ^ 2 > 22 * 22 or math.abs(hy - py) > 3 then
            core.mob_place(h.id, px + 1, py, pz + 1)
            hx, hy, hz = px + 1, py, pz + 1
        end
        local st = h.st
        -- What to fight: its master's foe, else the nearest within 9 of it.
        local tid: number?, tx: number, ty: number, tz: number = nil, 0, 0, 0
        if s.target and not SV.npc[s.target] and not SV.props[s.target] then
            local x, y, z = core.mob_pos(s.target)
            if x and (x - hx) ^ 2 + (z - hz) ^ 2 < 14 * 14 then tid, tx, ty, tz = s.target, x, y :: number, z :: number end
        end
        if tid == nil then
            local best = 81
            for _, id in core.mob_ids(hx, hy, hz, 9) do
                if not SV.npc[id] and not SV.props[id] and not SV.helpers[id] then
                    local x, y, z = core.mob_pos(id)
                    if x and (x - hx) ^ 2 + ((z :: number) - hz) ^ 2 < best then
                        best = (x - hx) ^ 2 + ((z :: number) - hz) ^ 2
                        tid, tx, ty, tz = id, x, y :: number, z :: number
                    end
                end
            end
        end
        if tid then
            local range = if st.kind == "bow" then 11 elseif st.kind == "magic" then 9 else 2.1
            local d2 = (tx - hx) ^ 2 + (tz - hz) ^ 2
            if d2 > range * range then
                if clock >= h.walk_at then
                    h.walk_at = clock + 0.4
                    core.mob_goto(h.id, tx, ty, tz)
                end
            else
                core.mob_face(h.id, tx, tz)
                if clock >= h.next_blow then
                    h.next_blow = clock + 1.05 * (st.spd or 1)
                    local dmg = math.random(st.dmin, st.dmax) + st.fire
                    local clip
                    if st.kind == "bow" then
                        clip = "bow_shoot"
                        SV.shoot(p, "arrow", hx, hy + CHEST + 0.3, hz, tx - hx, tz - hz, 24, 0.75, dmg)
                    elseif st.kind == "magic" then
                        clip = "staff_cast"
                        SV.shoot(p, "fire", hx, hy + 1.3, hz, tx - hx, tz - hz, 14, 1.1, dmg + 4 * s.lvl, { burst = 2.2 })
                    else
                        clip = "sword_slash"
                        SV.deal(p, s, tid, dmg, hx, hz, false)
                        tell(0, string.format("fx slash %.2f %.2f %.2f", tx, ty + CHEST, tz))
                        SV.sfx("slash", tx, ty + CHEST, tz)
                    end
                    core.mob_act(h.id, clip)
                    h.act_until = clock + (D.CLIP[clip] or 0.6)
                end
            end
        elseif (hx - px) ^ 2 + (hz - pz) ^ 2 > 3.5 * 3.5 and clock >= h.walk_at then
            h.walk_at = clock + 0.5
            core.mob_goto(h.id, px + 1, py, pz + 1)
        end
        if h.act_until > 0 and clock >= h.act_until then
            h.act_until = 0
            core.mob_act(h.id, "")
        end
        -- Struck by what stands near it, each at its kind's pace.
        for _, id in core.mob_ids(hx, hy, hz, 12) do
            local info = SV.mobs[id]
            if info and not SV.props[id] then
                local x, _, z = core.mob_pos(id)
                local reach = D.MOB_REACH[info.kind] or 2.4
                if x and (x - hx) ^ 2 + (z - hz) ^ 2 < reach * reach and clock >= (h.hits[id] or 0) then
                    h.hits[id] = clock + 1.8 * D.blow_every(info.lvl) + math.random()
                    -- an archer hits it now and then; it is its master they shoot at
                    if reach < 3 or math.random() < 0.35 then
                        local red = st.def / (st.def + 20 + 8 * info.lvl)
                        local dmg = (D.MOB_DMG[info.kind] or 3) * D.dmg_mult(info.lvl) * (if info.rank >= 1 then 1.5 else 1) *
                                    (1 - math.min(0.75, red)) * (1 - st.dr / 100)
                        h.life -= dmg
                    end
                end
            end
        end
        -- A potion of its master's when low.
        if h.life < st.life * 0.4 and s.lpot > 0 and clock >= h.sip_at and h.life > 0 then
            s.lpot -= 1
            h.sip_at = clock + 2.5
            h.life = math.min(st.life, h.life + st.life * 0.45)
            tell(0, string.format("fx drank_at %.2f %.2f %.2f", hx, hy, hz))
            SV.sfx("drink", hx, hy, hz)
            SV.msg(p, "YOUR HELPER DRINKS A LIFE POTION")
            s.dirty = true
        end
        -- It heals on its own: 1.5% of its life a second, about a minute to
        -- full (a 250th until 2026-11-29: four minutes, too slow to see), and
        -- what its gear replenishes on top.
        h.life = math.min(st.life, h.life + (st.life * 0.015 + (st.lreg or 0)) * dt)
        if h.life <= 0 then
            h.alive, h.life = false, 0
            h.dead_at = clock + 2.5
            core.mob_act(h.id, "sleep")
            SV.msg(p, `YOUR HELPER HAS FALLEN. THE GATE WARDEN RAISES IT FOR {D.HELPER_RAISE(s.lvl)} GOLD`)
            s.dirty = true
        end
    end

    -- ------------------------------------------------------------ quests

    -- A character's place in a giver's chain: { quest, state, count }, state
    -- 0 offered (or not yet, by level), 1 taken, 2 done and waiting to be paid.
    function SV.quest_of(s: PState, g: string): { number }
        local q = s.q[g]
        if q == nil then
            q = { 1, 0, 0 }
            s.q[g] = q
        end
        return q
    end

    function SV.tell_quest(p: number, s: PState, g: string)
        local q = SV.quest_of(s, g)
        tell(p, `q {g} {q[1]} {q[2]} {q[3]}`)
    end

    -- A collecting quest's count is what the pouch holds; done when enough.
    function SV.quest_check(p: number, s: PState)
        for _, g in D.GIVERS do
            local q = SV.quest_of(s, g)
            local def = D.QUESTS[g][q[1]]
            if def and q[2] >= 1 then
                local c = if def.kind == "collect" then s.mats[def.what] else q[3]
                local st = if c >= def.n then 2 else 1
                if c ~= q[3] or st ~= q[2] then
                    if st == 2 and q[2] ~= 2 then
                        SV.msg(p, `QUEST DONE: {def.name}. BACK TO {D.GIVER_NAME[g]}`)
                    end
                    q[3], q[2] = c, st
                    s.dirty = true
                    SV.tell_quest(p, s, g)
                end
            end
        end
    end

    function SV.quest_kill(p: number, s: PState, info: MobInfo)
        for _, g in D.GIVERS do
            local q = SV.quest_of(s, g)
            local def = D.QUESTS[g][q[1]]
            if def and q[2] == 1 and def.kind == "kill" and
               (def.what == info.kind or (def.what == "rank1" and info.rank >= 1) or
                (def.what == "rank2" and info.rank >= 2)) then
                q[3] += 1
                -- Told each time: quest_check tells only a change of state,
                -- and a kill quest's count is its own (the tracker stood at 0
                -- until the last one).
                s.dirty = true
                SV.tell_quest(p, s, g)
            end
        end
        SV.quest_check(p, s)
    end

    function SV.quest_accept(p: number, s: PState, g: string)
        local q = SV.quest_of(s, g)
        local def = D.QUESTS[g] and D.QUESTS[g][q[1]]
        if def == nil or q[2] ~= 0 or s.lvl < def.lvl or s.shop ~= g then
            return
        end
        q[2], q[3] = 1, 0
        -- A lord asked for that is already down (killed before the quest was
        -- taken) comes back to its lair, or the quest could not be done until
        -- the world is empty again.
        if def.kind == "kill" and D.MOB[def.what] and D.MOB[def.what].boss then
            for k, e in L.ENC do
                local st = SV.enc[k]
                if st and st.done then
                    for _, m in e.members do
                        if m[1] == def.what then SV.enc[k] = nil end
                    end
                end
            end
        end
        SV.msg(p, `QUEST TAKEN: {def.name}`)
        s.dirty = true
        SV.quest_check(p, s)
        SV.tell_quest(p, s, g)
    end

    function SV.quest_turn_in(p: number, s: PState, g: string)
        local q = SV.quest_of(s, g)
        local def = D.QUESTS[g] and D.QUESTS[g][q[1]]
        if def == nil or q[2] ~= 2 or s.shop ~= g then
            return
        end
        if def.kind == "collect" then
            if s.mats[def.what] < def.n then
                return
            end
            s.mats[def.what] -= def.n
            tell(p, `mt {table.concat(s.mats, " ")}`)
        end
        local gold, xp = D.quest_pay(def)
        s.gold += gold
        local it = SV.roll(math.max(s.lvl, def.lvl) + 1, 100, nil, def.rar)
        local k = free_slot(s.inv, D.BAG)
        local px, py, pz = core.player_pos(p)
        if k then
            s.inv[k] = it
            tell(p, `iv {k} {IT.encode(it)}`)
        elseif px then
            SV.drop_item(it, px, py, pz)
        end
        q[1], q[2], q[3] = q[1] + 1, 0, 0
        tell(p, `qdone {gold} {xp} {IT.encode(it)}`)
        SV.sfx_on(p, "quest")
        SV.give_xp(p, s, xp)
        s.dirty = true
        SV.quest_check(p, s)
        SV.tell_quest(p, s, g)
        tell(p, SV.stat_line(p, s))
    end

    -- ------------------------------------------------------------ the town's people

    function SV.spawn_npcs()
        if next(SV.npc) ~= nil then
            return
        end
        for _, n in L.NPCS do
            local id = core.spawn_mob(`arpg_core:{n.kind}`, n.x + 0.5, GROUND, n.z + 0.5)
            if id ~= 0 then
                SV.npc[id] = n
                core.mob_face(id, L.TX, L.TZ)
            end
        end
    end

    function SV.tell_npcs(p: number)
        for id, n in SV.npc do
            tell(p, string.format("npc %d %s %.1f %d %.1f", id, n.kind, n.x + 0.5, GROUND, n.z + 0.5))
        end
    end

    -- ------------------------------------------------------------ portals

    function SV.open_portal(p: number, s: PState)
        if s.zone == 0 then
            SV.msg(p, "YOU ARE IN TOWN")
            return
        end
        if s.tp <= 0 then
            SV.msg(p, "NO TOWN PORTAL SCROLLS")
            return
        end
        -- Not out of a shut den by a scroll either.
        local fx0, _, fz0 = core.player_pos(p)
        for k, ar in SV.arenas do
            if ar.shut and fx0 then
                for _, r in L.AREAS[L.ENC[k].area].rooms do
                    if fx0 >= r[1] and fx0 < r[3] + 1 and fz0 >= r[2] and fz0 < r[4] + 1 then
                        SV.msg(p, "NO WAY OUT WHILE IT LIVES")
                        return
                    end
                end
            end
        end
        local px, py, pz = core.player_pos(p)
        if px == nil then
            return
        end
        local fx, fz = px + 1.2, pz - 1.2
        if not SV.standable(fx, py, fz) then
            fx, fz = px, pz
        end
        local spot = L.TP_SPOTS[(p % #L.TP_SPOTS) + 1]
        s.tp -= 1
        SV.portals[p] = { fx = fx, fy = py, fz = fz, tx = spot[1], ty = spot[2], tz = spot[3] }
        s.tp_cool = clock + 1
        tell(0, string.format("tp %d %.2f %.2f %.2f %.2f %.2f %.2f", p, fx, py, fz, spot[1], spot[2], spot[3]))
        SV.sfx("portal", fx, py, fz)
        tell(p, SV.stat_line(p, s))
        s.dirty = true
    end

    function SV.close_portal(p: number)
        if SV.portals[p] then
            SV.portals[p] = nil
            tell(0, `tpx {p}`)
        end
    end

    -- Through a portal: who walks into either end comes out of the other; its
    -- owner coming back from town closes it.
    function SV.step_portals()
        for q, s in SV.players do
            if clock < s.tp_cool then
                continue
            end
            local x, y, z = core.player_pos(q)
            if x == nil then
                continue
            end
            for owner, t in SV.portals do
                if (x - t.fx) ^ 2 + (z - t.fz) ^ 2 < 0.8 and math.abs(y - t.fy) < 2 then
                    core.player_place(q, t.tx, t.ty, t.tz + 1.6)
                    s.tp_cool = clock + 1.5
                    break
                elseif (x - t.tx) ^ 2 + (z - t.tz) ^ 2 < 0.8 and math.abs(y - t.ty) < 2 then
                    core.player_place(q, t.fx + 1.4, t.fy, t.fz + 1.4)
                    s.tp_cool = clock + 1.5
                    if q == owner then
                        SV.close_portal(owner)
                    end
                    break
                end
            end
        end
    end

    -- ------------------------------------------------------------ messages

    -- The corners of a way round what stands between a player and `to`, told
    -- to their machine, which walks it.
    function SV.send_way(p: number, px: number, py: number, pz: number, to: {number})
        local cells = core.find_path(math.floor(px), math.floor(py + 0.01), math.floor(pz), math.floor(to[1]),
                                     math.floor(to[2] + 0.01), math.floor(to[3]), 2, 1, 3, false, 3000, 1.5, true)
        if #cells <= 3 then
            return
        end
        local parts = { "way" }
        for i = 1, #cells, 3 do
            table.insert(parts, string.format("%.1f %.1f", cells[i] + 0.5, cells[i + 2] + 0.5))
        end
        tell(p, table.concat(parts, " "))
    end

    -- Somewhere to walk to and do a thing at: a merchant, the stash, a
    -- waypoint, a chest, an item on the ground.
    function SV.go(p: number, s: PState, goal: any, x: number, y: number, z: number)
        s.goal, s.target = goal, nil
        local px, py, pz = core.player_pos(p)
        if px then
            SV.send_way(p, px, py, pz, { x, y, z })
        end
        tell(p, string.format("goto %.2f %.2f %.2f", x, y, z))
    end

    function SV.thing_near(at: {number}): (any, number, number, number)
        local best, bd = nil, 2.2
        local bx, by, bz = 0, 0, 0
        local function consider(goal: any, x: number, y: number, z: number)
            local d = math.sqrt((at[1] - x) ^ 2 + (at[3] - z) ^ 2)
            if d < bd and math.abs(at[2] - y) < 3 then
                best, bd, bx, by, bz = goal, d, x, y, z
            end
        end
        for id, g in SV.ground do
            if IT.loose(g.code) == nil or string.sub(g.code, 1, 1) == "!" then
                consider({ kind = "item", id = id }, g.x, g.y, g.z)
            end
        end
        consider({ kind = "stash" }, L.STASH[1] + 0.5, GROUND, L.STASH[2] + 0.5)
        for k, w in L.WPS do
            consider({ kind = "wp", k = k }, w.x + 0.5, GROUND, w.z + 0.5)
        end
        for k, c in L.CHESTS do
            if not SV.chest_open[k] then
                consider({ kind = "chest", k = k }, c.x + 0.5, GROUND, c.z + 0.5)
            end
        end
        return best, bx, by, bz
    end

    asked = function(p: number, text: string)
        local s = SV.players[p]
        if s == nil then
            return
        end
        local w = words(text)
        local cmd = w[1]
        local px, py, pz = core.player_pos(p)
        if px == nil then
            return
        end
        if cmd == "class" then
            local k = tonumber(w[2]) or 0
            if s.cls ~= 0 or D.CLASS[k] == nil then
                return
            end
            s.cls = k
            s.ranks = { 1, 0, 0, 0 }
            for e, name in D.CLASS[k].gear do
                local it = { b = D.BASE_OF[name], r = 0, l = 1, x = 0, a = {} }
                s.eq[e] = it
            end
            SV.recompute(p, s)
            core.heal(p, 1000)
            s.mana = s.st.mana
            SV.send_list(p, "eq", s.eq, 10)
            tell(p, "picked")
            SV.save(s)
            return
        end
        if s.cls == 0 then
            return
        end
        if cmd == "move" then
            local o, d = SV.read_ray(w, 2)
            if o == nil then
                return
            end
            local id, mob = SV.mob_on_ray(o :: {number}, d :: {number}, { px, py, pz }, true)
            -- The left button held on the creature a skill is walking up to
            -- asks again every 0.15 s: that keeps the skill, another place drops it.
            if id == nil or id ~= s.target then
                s.pending = nil
            end
            if id and SV.npc[id] then
                local m = mob :: { number }
                SV.go(p, s, { kind = "npc", id = id }, m[1], m[2], m[3])
                return
            end
            s.goal = nil
            s.target = id
            local at = mob or SV.ground_on_ray(o :: {number}, d :: {number}, { px, py, pz })
            if id == nil and at then
                local thing, tx, ty, tz = SV.thing_near(at)
                if thing then
                    SV.go(p, s, thing, tx, ty, tz)
                    return
                end
            end
            if at ~= nil then
                SV.send_way(p, px, py, pz, at)
            end
            s.way_at = clock
        elseif cmd == "pick" then
            local id = tonumber(w[2]) or 0
            local g = SV.ground[id]
            if g then
                SV.go(p, s, { kind = "item", id = id }, g.x, g.y, g.z)
            end
        elseif cmd == "cast" then
            local o, d = SV.read_ray(w, 3)
            if o ~= nil then
                SV.cast(p, s, tonumber(w[2]) or 0, o :: {number}, d :: {number})
            end
        elseif cmd == "drink" then
            if w[2] == "life" and s.lpot > 0 and core.health(p) < s.st.life then
                s.lpot -= 1
                core.heal(p, math.max(1, math.floor(s.st.life * 0.4)))
                tell(p, "drank life")
                SV.sfx_on(p, "drink")
            elseif w[2] == "mana" and s.mpot > 0 and s.mana < s.st.mana then
                s.mpot -= 1
                s.mana = math.min(s.st.mana, s.mana + s.st.mana * 0.5)
                tell(p, "drank mana")
                SV.sfx_on(p, "drink")
            end
            s.dirty = true
            tell(p, SV.stat_line(p, s))
        elseif cmd == "town" then
            SV.open_portal(p, s)
        elseif cmd == "stat" then
            local k = ({ "str", "dex", "vit", "ene" })[tonumber(w[2]) or 0]
            if k and s.sp > 0 then
                s.sp -= 1
                (s :: any)[k] += 1
                SV.recompute(p, s)
                s.dirty = true
            end
        elseif cmd == "skill" then
            local k = tonumber(w[2]) or 0
            local sk = D.CLASS[s.cls].skills[k]
            if sk and s.kp > 0 and s.lvl >= sk.lvl and s.ranks[k] < D.MAX_RANK then
                s.kp -= 1
                s.ranks[k] += 1
                SV.recompute(p, s)
                s.dirty = true
            end
        elseif cmd == "equip" then
            SV.equip(p, s, tonumber(w[2]) or 0)
        elseif cmd == "unequip" then
            SV.unequip(p, s, tonumber(w[2]) or 0)
        elseif cmd == "drop" then
            local k = tonumber(w[2]) or 0
            local it = s.inv[k]
            if it then
                s.inv[k] = nil
                tell(p, `iv {k}`)
                SV.drop_item(it, px, py, pz)
                s.dirty = true
            end
        elseif cmd == "idol" then
            IDOLS.use(p, s, tonumber(w[2]) or 0, px, py, pz, SV, L, D.blow_every, function(line) tell(p, line) end)
        elseif cmd == "buy" then
            SV.buy(p, s, tonumber(w[2]) or 0)
        elseif cmd == "sell" then
            SV.sell(p, s, tonumber(w[2]) or 0)
        elseif cmd == "rebuy" then
            SV.rebuy(p, s, tonumber(w[2]) or 0)
        elseif cmd == "hire" or cmd == "hraise" or cmd == "hgive" or cmd == "htake" then
            SV.helper_command(p, s, cmd, tonumber(w[2]) or 0)
        elseif cmd == "qaccept" then
            SV.quest_accept(p, s, w[2] or "")
        elseif cmd == "qturn" then
            SV.quest_turn_in(p, s, w[2] or "")
        elseif cmd == "stash" or cmd == "unstash" then
            if not s.stash_open then
                return
            end
            local k = tonumber(w[2]) or 0
            local from, to, fw, tw, n = s.inv, s.stash, "iv", "sx", D.STASH
            if cmd == "unstash" then
                from, to, fw, tw, n = s.stash, s.inv, "sx", "iv", D.BAG
            end
            local it = from[k]
            local j = free_slot(to, n)
            if it and j then
                from[k], to[j] = nil, it
                tell(p, `{fw} {k}`)
                tell(p, `{tw} {j} {IT.encode(it)}`)
                s.dirty = true
            end
        elseif cmd == "wp" then
            local k = tonumber(w[2]) or 0
            local wp = L.WPS[k]
            if wp and s.at_wp and bit32.btest(s.wps, bit32.lshift(1, k - 1)) then
                core.player_place(p, wp.x + 0.5, GROUND, wp.z + 3.5)
                s.target, s.goal = nil, nil
            end
        elseif cmd == "close" then
            s.shop, s.stash_open = nil, false
        end
    end

    core.event.on("core:net_message", function(ev)
        asked(ev.player :: number, ev.text :: string)
    end)

    -- ---------------------------------------------------------------- the tick

    -- The creature being gone for: struck while in reach, or shot at from a
    -- bow's range. A pending melee skill is the blow when it lands.
    function SV.step_target(p: number, s: PState, px: number, py: number, pz: number)
        if s.target == nil then
            return
        end
        local x, y, z = core.mob_pos(s.target)
        if x == nil then
            s.target, s.pending = nil, nil
            tell(p, "unchase")
            return
        end
        local ranged = s.st.bow and s.pending == nil
        local reach = if ranged then D.BOW_RANGE else D.REACH
        tell(p, string.format("chase %.2f %.2f %.2f %.1f", x, y, z, reach - 0.6))
        local moved = (x - s.way_to[1]) ^ 2 + (z - s.way_to[3]) ^ 2 > 1
        if clock - s.way_at > 0.5 or (moved and clock - s.way_at > 0.15) then
            s.way_at, s.way_to = clock, { x, y, z }
            SV.send_way(p, px, py, pz, { x, y, z })
        end
        if (x - px) ^ 2 + (z - pz) ^ 2 <= reach * reach and math.abs(y - py) < 3 and clock >= s.next_blow then
            s.next_blow = clock + 0.55 * s.st.spd * 100 / (100 + s.st.ias) *
                          (if s.cls == 1 then D.WARRIOR_PACE else 1)
            if ranged then
                SV.loose(p, s, { x, y + CHEST, z }, nil)
            elseif s.pending then
                local cost = D.CLASS[s.cls].skills[s.pending].cost
                if s.mana >= cost then
                    s.mana -= cost
                    SV.strike(p, s, s.target, s.pending)
                else
                    tell(p, "nomana")
                    SV.sfx_on(p, "nomana")
                    SV.strike(p, s, s.target, nil)
                end
                s.pending = nil
            else
                SV.strike(p, s, s.target, nil)
            end
        end
    end

    -- A goal reached: what it was for.
    function SV.step_goal(p: number, s: PState, px: number, py: number, pz: number)
        local g = s.goal
        if g == nil then
            return
        end
        local x, _y, z
        local reach = 1.8
        if g.kind == "npc" then
            x, _y, z = core.mob_pos(g.id)
            reach = 3.2
        elseif g.kind == "item" then
            local it = SV.ground[g.id]
            if it then
                x, _y, z = it.x, it.y, it.z
            end
        elseif g.kind == "stash" then
            x, _y, z = L.STASH[1] + 0.5, GROUND, L.STASH[2] + 0.5
            reach = 2.6
        elseif g.kind == "wp" then
            local w = L.WPS[g.k]
            x, _y, z = w.x + 0.5, GROUND, w.z + 0.5
            reach = 1.6
        elseif g.kind == "chest" then
            local c = L.CHESTS[g.k]
            x, _y, z = c.x + 0.5, GROUND, c.z + 0.5
            reach = 2.4
        end
        if x == nil then
            s.goal = nil
            return
        end
        if (x - px) ^ 2 + ((z :: number) - pz) ^ 2 > reach * reach then
            return
        end
        s.goal = nil
        if g.kind == "npc" then
            SV.open_shop(p, s, SV.npc[g.id].kind)
        elseif g.kind == "item" then
            SV.pick(p, s, g.id)
        elseif g.kind == "stash" then
            s.stash_open = true
            tell(p, "stash 1")
            SV.send_list(p, "sx", s.stash, D.STASH)
        elseif g.kind == "chest" then
            SV.open_chest(g.k, px, py, pz, p)
        end
    end

    function SV.open_chest(k: number, px: number, py: number, pz: number, p: number)
        if SV.chest_open[k] then
            return
        end
        local c = L.CHESTS[k]
        SV.chest_open[k] = true
        blocks()
        core.set_block(c.x, GROUND, c.z, B.coffer_open)
        local s = SV.players[p]
        local mf = s and s.st.mf or 0
        for _ = 1, math.random(2, 3) do
            SV.drop_item(SV.roll(c.level, mf + 50), c.x + 0.5, GROUND, c.z + 0.5)
        end
        SV.drop(`${math.random(10, 30) * c.level}`, c.x + 0.5, GROUND, c.z + 0.5)
        for _, m in { 1, 4, 5 } do
            if math.random() < (if m == 5 then 0.3 else 0.5) then SV.drop(`%{m}`, c.x + 0.5, GROUND, c.z + 0.5) end
        end
    end

    -- Gold, potions and globes are taken by walking over them.
    function SV.step_ground()
        for id, g in SV.ground do
            local what = IT.loose(g.code)
            if what == nil then
                continue
            end
            for p, s in SV.players do
                local x, y, z = core.player_pos(p)
                if x ~= nil and s.cls > 0 and (x - g.x) ^ 2 + (z - g.z) ^ 2 < 1.6 and math.abs(y - g.y) < 2 then
                    SV.pick(p, s, id)
                    break
                end
            end
        end
    end

    -- The encounters: woken by somebody near, followed while they stand, done
    -- once every one of them is down. One the engine took away for want of
    -- anybody near (a creature goes with nobody within 72) comes back next time.
    function SV.step_encounters()
        local where = {}
        for p in SV.players do
            local x, y, z = core.player_pos(p)
            if x then
                table.insert(where, { x, y, z })
            end
        end
        for k, e in L.ENC do
            local st = SV.enc[k]
            if st == nil then
                st = { woke = false, ids = {}, left = table.clone(e.members), done = false }
                SV.enc[k] = st
            end
            if st.done then
                continue
            end
            if not st.woke then
                for _, w in where do
                    if (w[1] - e.x) ^ 2 + (w[3] - e.z) ^ 2 < 20 * 20 and L.at(w[1], w[3]) ~= 1 then
                        st.woke = true
                        break
                    end
                end
                if st.woke then
                    local lvl = L.level_at(e.x, GROUND, e.z)
                    for i, m in st.left do
                        local a = i * 2.4
                        local r = if m[2] >= 2 then 0 else 1.5 + (i % 3)
                        local x, z = e.x + 0.5 + math.cos(a) * r, e.z + 0.5 + math.sin(a) * r
                        if not SV.standable(x, GROUND, z) then
                            x, z = e.x + 0.5, e.z + 0.5
                        end
                        local id = core.spawn_mob(m[1], x, GROUND, z)
                        if id ~= 0 then
                            local info = SV.new_info(m[1], lvl, m[2], if m[2] >= 2 then e.name else nil)
                            SV.mobs[id] = info
                            core.mob_blow_every(id, D.blow_every(lvl))
                            st.ids[id] = { m = m, x = x, z = z }
                        end
                    end
                    st.left = {}
                end
                continue
            end
            for id, held in st.ids do
                local x, y, z = core.mob_pos(id)
                if x ~= nil then
                    held.x, held.z = x, z
                    -- A lord keeps to its lair: one led out after somebody (an
                    -- archer backs off from a body near it, 70 nodes in a
                    -- fight) is put back where it waited.
                    if held.m[2] == 3 and L.at(x, z) ~= e.area then
                        local cx, cy, cz = math.floor(x), math.floor(y + 0.01), math.floor(z)
                        core.push_mobs(cx, cy, cz, e.x - cx, GROUND - cy, e.z - cz)
                    end
                    continue
                end
                st.ids[id] = nil
                SV.mobs[id] = nil
                local dead = SV.killed[id]
                SV.killed[id] = nil
                if not dead then
                    local near = false
                    for _, w in where do
                        if (w[1] - held.x) ^ 2 + (w[3] - held.z) ^ 2 < 55 * 55 then
                            near = true
                        end
                    end
                    if not near then
                        table.insert(st.left, held.m)   -- went for want of anybody: it comes back
                    end
                end
            end
            if next(st.ids) == nil then
                if #st.left == 0 then
                    st.done = true
                    if e.slot and L.level_done then L.level_done(e) end
                else
                    st.woke = false
                end
            end
        end
        IDOLS.barrel.step(L.PROPS, SV.prop_st, GROUND)
        -- The things to break: stood up when somebody comes within 24, and
        -- once broken, broken until the world is empty.
        for k, pr in L.PROPS do
            local st = SV.prop_st[k]
            if st == nil then
                st = {} :: PropSt
                SV.prop_st[k] = st
            end
            if st.broken then
                continue
            end
            if st.id then
                if core.mob_pos(st.id) == nil then
                    st.broken = SV.killed[st.id] == true
                    SV.props[st.id], SV.mobs[st.id], SV.killed[st.id] = nil, nil, nil
                    st.id = nil
                end
                continue
            end
            for _, w in where do
                if (w[1] - pr.x - 0.5) ^ 2 + (w[3] - pr.z - 0.5) ^ 2 < 24 * 24 then
                    local id = core.spawn_mob(pr.kind, pr.x + 0.5, GROUND, pr.z + 0.5)
                    if id ~= 0 then
                        st.id = id
                        SV.props[id] = k
                        SV.mobs[id] = SV.new_info(pr.kind, L.AREAS[pr.area].level, 0)
                        core.mob_face(id, pr.x + 0.5 + math.cos(k), pr.z + 0.5 + math.sin(k))
                    end
                    break
                end
            end
        end
    end

    -- The town keeps nothing out of the zones: a creature that follows somebody
    -- in is put back out past the gate (core.mob_ids lists no worker, so the
    -- town's people stay).
    function SV.keep_town_clear()
        for _, id in core.mob_ids(L.TX, GROUND, L.TZ, 32) do
            local x, y, z = core.mob_pos(id)
            if x ~= nil and L.at(x, z) == 1 then
                local cx, cy, cz = math.floor(x), math.floor(y + 0.01), math.floor(z)
                core.push_mobs(cx, cy, cz, L.TX + 25 - cx, GROUND - cy, L.TZ - cz)
            end
        end
    end

    -- What the zone a player stands in does: its level scales what a blow
    -- takes off them, their defence and damage reduction take some back.
    function SV.step_player(p: number, s: PState, dt: number, px: number, py: number, pz: number)
        if s.clip_until and clock >= s.clip_until then
            s.clip_until = nil
            core.player_clip(p, "")
        end
        -- A leap coming down: the blow where the body is, whatever stopped it short.
        if s.leap and clock >= s.leap.at then
            local hit = s.leap.hit
            s.leap = nil
            for _, m in SV.around(px, py, pz, 3) do
                SV.deal(p, s, m, hit, px, pz, true)
            end
            tell(0, string.format("fx cleave %.2f %.2f %.2f", px, py, pz))
            SV.sfx("whirl", px, py, pz)
            SV.anim(p, s, "leap_slam")
        end
        local n = L.at(px, pz)
        local a = L.AREAS[n]
        local zone = if a then a.zone else s.zone
        if zone ~= s.zone then
            if zone == 0 and s.zone > 0 then
                s.restock = true
            end
            s.zone = zone
        end
        if n == 0 and core.health(p) > 0 and not L.in_exit(px, py, pz) then
            -- On the high ground, or nowhere this world has: back to town.
            core.player_place(p, L.SPAWN[1], L.SPAWN[2], L.SPAWN[3])
        end
        local lvl = L.level_at(px, py, pz)
        local red = s.st.def / (s.st.def + 20 + 8 * lvl)
        local hurt = D.dmg_mult(lvl) * (1 - math.min(0.75, red)) * (1 - s.st.dr / 100)
        if clock < s.evade_until then
            hurt = 0
        end
        local walk = (1 + s.st.frw / 100) * (if clock < (s.slow_until or 0) then 0.4 else 1)
        if s.slow_until and clock >= s.slow_until then
            s.slow_until = nil
            s.factors = ""
        end
        local regen = (s.st.life or 20) / 20 * 0.5
        local key = string.format("%.2f %.2f %.2f", walk, hurt, regen)
        if key ~= s.factors then
            s.factors = key
            core.player_factors(p, walk, 1, math.clamp(hurt, 0, 10), math.clamp(regen, 0, 10))
        end
        s.mana = math.min(s.st.mana, s.mana + (1.2 + 0.03 * s.st.ene) * (1 + s.st.mreg / 100) * dt)
        if s.st.lreg > 0 then
            s.lreg_acc += s.st.lreg * dt
            if s.lreg_acc >= 1 then
                core.heal(p, math.floor(s.lreg_acc))
                s.lreg_acc -= math.floor(s.lreg_acc)
            end
        end
        -- At a waypoint: the ones known, and this one known from now on.
        local at_wp = nil
        for k, w in L.WPS do
            if (px - w.x - 0.5) ^ 2 + (pz - w.z - 0.5) ^ 2 < 2.6 then
                at_wp = k
            end
        end
        if at_wp ~= s.at_wp then
            s.at_wp = at_wp
            if at_wp then
                local bitk = bit32.lshift(1, at_wp - 1)
                if not bit32.btest(s.wps, bitk) then
                    s.wps = bit32.bor(s.wps, bitk)
                    SV.msg(p, "WAYPOINT ACTIVATED")
                    s.dirty = true
                end
                tell(p, `wpo 1 {s.wps}`)
            else
                tell(p, "wpo 0")
            end
        end
        -- A shop or the stash shuts when walked away from.
        if s.shop or s.stash_open then
            local far = true
            if s.stash_open and (px - L.STASH[1]) ^ 2 + (pz - L.STASH[2]) ^ 2 < 25 then
                far = false
            end
            if s.shop then
                for _, npc in SV.npc do   -- the town's, and those an idol called
                    if npc.kind == s.shop and (px - npc.x) ^ 2 + (pz - npc.z) ^ 2 < 36 then
                        far = false
                    end
                end
            end
            if far then
                s.shop, s.stash_open = nil, false
                tell(p, "shop -")
                tell(p, "stash 0")
            end
        end
        if s.cls > 0 then
            SV.step_target(p, s, px, py, pz)
            SV.step_helper(p, s, dt, px, py, pz)
            SV.step_goal(p, s, px, py, pz)
        end
    end

    -- Every quarter second: the champions, named ones and lords near each
    -- player, for their machine to ring, and the creature they last went for.
    function SV.tell_elites(p: number, s: PState, px: number, py: number, pz: number)
        local parts = { "els" }
        for _, id in core.mob_ids(px, py, pz, 40) do
            local info = SV.mobs[id]
            if info and info.rank > 0 and #parts < 16 then
                local x, y, z = core.mob_pos(id)
                if x then
                    table.insert(parts, string.format("%.1f,%.1f,%.1f,%d", x, y, z, info.rank))
                end
            end
        end
        tell(p, table.concat(parts, " "))
        local id = s.target or s.last_hit
        local info = id and SV.mobs[id]
        if id and core.mob_pos(id) ~= nil then
            info = info or SV.info(id)
            if info then
                tell(p, string.format("tgt %.3f %d %d %s", math.clamp(1 - info.taken / info.real, 0, 1), info.rank,
                                      id, info.name))
            end
        else
            s.last_hit = nil
            tell(p, "tgt")
        end
        local h = s.helper
        local hx, hy, hz = nil, 0, 0
        if h.id ~= 0 then hx, hy, hz = core.mob_pos(h.id) end
        if hx and h.alive then
            tell(p, string.format("hp %d %.2f %.2f %.2f %d %d", h.id, hx, hy, hz, math.floor(h.life),
                                  math.floor(h.st.life or 1)))
        else
            tell(p, "hp")
        end
    end

    -- Nobody left: the world is new again for whoever comes next.
    function SV.reset()
        for id in SV.props do   -- a worker stays where it was put: take the unbroken away
            core.mob_remove(id)
        end
        for k, ar in SV.arenas do
            if ar.shut then SV.set_arena(k, L.ENC[k], false) end
        end
        SV.enc, SV.mobs, SV.killed, SV.proj = {}, {}, {}, {}
        SV.props, SV.prop_st = {}, {}
        SV.traps, SV.trap_fx = {}, {}
        SV.ground, SV.portals = {}, {}
        blocks()
        for k in SV.chest_open do
            local c = L.CHESTS[k]
            core.set_block(c.x, GROUND, c.z, B.coffer)
        end
        SV.chest_open = {}
        core.log("arpg_game: nobody here; the zones are new again")
    end

    -- A kill quest that can still be done: what it asks for, when none of it
    -- is left standing or waiting in the zones (killed before the quest was
    -- taken, or the count asks for more than a world holds -- ten champions
    -- where the Grey Waste has eight), comes back -- the packs that had it,
    -- done, far from every player, so nothing appears in sight.
    function SV.quest_foes()
        local where: { { number } } = {}
        for q in SV.players do
            local x, _, z = core.player_pos(q)
            if x then table.insert(where, { x :: number, z :: number }) end
        end
        for p, s in SV.players do
            for _, g in D.GIVERS do
                local q = SV.quest_of(s, g)
                local def = D.QUESTS[g][q[1]]
                if def and q[2] == 1 and def.kind == "kill" then
                    local function wanted(m: { any }): boolean
                        return m[1] == def.what or (def.what == "rank1" and m[2] >= 1) or
                               (def.what == "rank2" and m[2] >= 2)
                    end
                    local left = 0
                    for k, e in L.ENC do
                        local a = L.AREAS[e.area]
                        local st = SV.enc[k]
                        if a and not a.slot and not (st and st.done) then
                            for _, m in (if st and st.woke then {} else (st and st.left or e.members)) do
                                if wanted(m) then left += 1 end
                            end
                            for id, held in (if st then st.ids else {}) do
                                if wanted(held.m) and core.mob_pos(id) ~= nil then left += 1 end
                            end
                        end
                    end
                    if left == 0 then
                        local back = 0
                        for k, e in L.ENC do
                            local a = L.AREAS[e.area]
                            local st = SV.enc[k]
                            local far = true
                            for _, w in where do
                                if (w[1] - e.x) ^ 2 + (w[2] - e.z) ^ 2 < 45 * 45 then far = false end
                            end
                            if a and not a.slot and st and st.done and far then
                                for _, m in e.members do
                                    if wanted(m) then
                                        SV.enc[k] = nil
                                        back += 1
                                        break
                                    end
                                end
                            end
                        end
                        if back > 0 then
                            SV.msg(p, "THE DEAD RISE AGAIN IN THE ZONES")
                        end
                    end
                end
            end
        end
    end

    -- The traps (L.TRAPS), once each until the world is empty: stepped near
    -- (2.2), a burst of fire 1.4 s after a warning ring (more than half a
    -- life to whoever is still within 4.5), six patches of the floor gone
    -- electric for 5 s after 1 s of flicker (a twelfth of a life each half
    -- second in one), or four champions of the zone round whoever set it off.
    SV.traps = {} :: { [number]: boolean }   -- by its place in L.TRAPS: gone off
    SV.trap_fx = {} :: { any }                -- what is still to happen: { t, kind, ... }
    function SV.trap_hurt(p: number, s: PState, share: number)
        if clock < s.evade_until or core.health(p) <= 0 then return end
        core.damage(p, math.max(1, math.floor((s.st.life or 20) * share * (1 - (s.st.dr or 0) / 100))))
    end
    function SV.step_traps()
        for k, t in L.TRAPS do
            if SV.traps[k] then continue end
            for p, s in SV.players do
                local x, y, z = core.player_pos(p)
                if x and s.cls > 0 and core.health(p) > 0 and (x - t.x - 0.5) ^ 2 + (z - t.z - 0.5) ^ 2 < 2.2 * 2.2 and
                   math.abs(y - GROUND) < 1.5 then
                    SV.traps[k] = true
                    local cx, cz = t.x + 0.5, t.z + 0.5
                    if t.kind == "fire" then
                        tell(0, string.format("trap fire %.2f %d %.2f", cx, GROUND, cz))
                        table.insert(SV.trap_fx, { t = clock + 1.4, kind = "boom", x = cx, z = cz })
                    elseif t.kind == "shock" then
                        local pts = { { x, z } }
                        for i = 1, 5 do
                            local a, d = math.random() * 2 * math.pi, 1.5 + math.random() * 4
                            local px, pz = cx + math.cos(a) * d, cz + math.sin(a) * d
                            if L.at(px, pz) ~= 0 then table.insert(pts, { px, pz }) end
                        end
                        local parts = { "trap shock" }
                        for _, q in pts do table.insert(parts, string.format("%.1f %.1f", q[1], q[2])) end
                        tell(0, table.concat(parts, " "))
                        table.insert(SV.trap_fx, { t = clock + 1.0, kind = "shock", pts = pts, until_t = clock + 6.0 })
                    elseif t.kind == "spikes" then
                        -- A line of spikes from the trap through whoever set it
                        -- off, one patch after another: run across it, not along.
                        local dx, dz = x - cx, z - cz
                        local l = math.sqrt(dx * dx + dz * dz)
                        if l < 0.3 then dx, dz, l = 1, 0, 1 end
                        dx, dz = dx / l, dz / l
                        tell(0, string.format("trap spikes %.2f %d %.2f %.3f %.3f", cx, GROUND, cz, dx, dz))
                        SV.sfx("spikes", cx, GROUND, cz)
                        for i = 0, 7 do
                            table.insert(SV.trap_fx, { t = clock + 0.7 + i * 0.16, kind = "spike",
                                                       x = cx + dx * i * 1.3, z = cz + dz * i * 1.3 })
                        end
                    elseif t.kind == "frost" then
                        tell(0, string.format("trap frost %.2f %d %.2f", cx, GROUND, cz))
                        SV.sfx("nova", cx, GROUND, cz)
                        table.insert(SV.trap_fx, { t = clock + 0.9, kind = "freeze", x = cx, z = cz })
                    elseif t.kind == "gas" then
                        tell(0, string.format("trap gas %.2f %d %.2f", cx, GROUND, cz))
                        SV.sfx("gas", cx, GROUND, cz)
                        table.insert(SV.trap_fx, { t = clock + 0.6, kind = "gas", x = cx, z = cz, until_t = clock + 7.6 })
                    else
                        local zone = L.AREAS[t.area].zone
                        local kinds = KINDS[zone] or KINDS[1]
                        for i = 1, 4 do
                            local a = i * math.pi / 2 + math.random()
                            local mx, mz = x + math.cos(a) * 5, z + math.sin(a) * 5
                            if not SV.standable(mx, GROUND, mz) then mx, mz = cx, cz end
                            local kind = "arpg_core:" .. kinds[1 + math.random(0, #kinds - 1)]
                            local id = core.spawn_mob(kind, mx, GROUND, mz)
                            if id ~= 0 then
                                SV.mobs[id] = SV.new_info(kind, L.level_at(mx, GROUND, mz), 1)
                                core.mob_blow_every(id, D.blow_every(t.level))
                            end
                        end
                        tell(0, string.format("trap horde %.2f %d %.2f", x, GROUND, z))
                        SV.msg(p, "AN AMBUSH! CHAMPIONS ALL ROUND YOU")
                    end
                    break
                end
            end
        end
    end
    function SV.step_trap_fx()
        for i = #SV.trap_fx, 1, -1 do
            local f: any = SV.trap_fx[i]
            if clock < f.t then continue end
            if f.kind == "boom" then
                tell(0, string.format("trap boom %.2f %d %.2f", f.x :: number, GROUND, f.z :: number))
                SV.sfx("boom", f.x :: number, GROUND, f.z :: number)
                for p, s in SV.players do
                    local x, _, z = core.player_pos(p)
                    if x and (x - f.x) ^ 2 + (z - f.z) ^ 2 < 4.5 * 4.5 then SV.trap_hurt(p, s, 0.55) end
                end
                table.remove(SV.trap_fx, i)
            elseif f.kind == "spike" then
                for p, s in SV.players do
                    local x, _, z = core.player_pos(p)
                    if x and (x - f.x) ^ 2 + (z - f.z) ^ 2 < 1.1 * 1.1 then SV.trap_hurt(p, s, 0.22) end
                end
                table.remove(SV.trap_fx, i)
            elseif f.kind == "freeze" then
                for p, s in SV.players do
                    local x, _, z = core.player_pos(p)
                    if x and (x - f.x) ^ 2 + (z - f.z) ^ 2 < 5 * 5 then
                        SV.trap_hurt(p, s, 0.15)
                        s.slow_until = clock + 4
                        s.factors = ""   -- told again: walking at 40%
                        SV.msg(p, "FROZEN!")
                    end
                end
                table.remove(SV.trap_fx, i)
            elseif f.kind == "gas" then
                for p, s in SV.players do
                    local x, _, z = core.player_pos(p)
                    if x and (x - f.x) ^ 2 + (z - f.z) ^ 2 < 4 * 4 then SV.trap_hurt(p, s, 0.045) end
                end
                f.t = clock + 0.5
                if clock >= f.until_t then table.remove(SV.trap_fx, i) end
            elseif f.kind == "shock" then
                for p, s in SV.players do
                    local x, _, z = core.player_pos(p)
                    if x then
                        for _, q in f.pts do
                            if (x - q[1]) ^ 2 + (z - q[2]) ^ 2 < 1.4 * 1.4 then
                                SV.trap_hurt(p, s, 0.085)
                                break
                            end
                        end
                    end
                end
                f.t = clock + 0.5
                if clock >= f.until_t then table.remove(SV.trap_fx, i) end
            end
        end
    end

    -- A den shut while its lord lives (D.MOB's arena: the Butcher): whoever
    -- is in its rooms with the lord up and about cannot get out until it is
    -- down -- a wall of red light across its corridor, one cell past the
    -- rooms. Open again when it falls, and when nobody is left in the rooms
    -- (a player killed there is back in town).
    SV.arenas = {} :: { [number]: { cells: { { number } }, shut: boolean } }   -- by encounter
    function SV.arena_cells(e: any): { { number } }
        local a = L.AREAS[e.area]
        local f = a.from and L.AREAS[L.BY_KEY[a.from]]
        if f == nil then return {} end
        local function in_rooms(x: number, z: number): boolean
            for _, r in a.rooms do
                if x >= r[1] and x <= r[3] and z >= r[2] and z <= r[4] then return true end
            end
            return false
        end
        local vertical = f.j ~= a.j
        local dir = if vertical then math.sign(f.cz - a.cz) else math.sign(f.cx - a.cx)
        local x, z = a.cx, a.cz
        for _ = 1, 60 do
            if not in_rooms(x, z) then break end
            if vertical then z += dir else x += dir end
        end
        local cells = {}
        for k = -2, 2 do
            table.insert(cells, if vertical then { a.cx + k, z } else { x, a.cz + k })
        end
        return cells
    end
    function SV.set_arena(k: number, e: any, shut: boolean)
        local ar = SV.arenas[k]
        if ar == nil then
            ar = { cells = SV.arena_cells(e), shut = false }
            SV.arenas[k] = ar
        end
        if ar.shut == shut then return end
        ar.shut = shut
        local id = if shut then core.node_id("arpg_core:barrier") else 0
        for _, c in ar.cells do
            for y = GROUND, GROUND + 2 do core.set_block(c[1], y, c[2], id) end
        end
        local mid = ar.cells[3]
        if mid then core.play_sound("arpg_crypt:seal", mid[1] + 0.5, GROUND + 1, mid[2] + 0.5) end
    end
    function SV.step_arenas()
        for k, e in L.ENC do
            local lord = e.members[1]
            if not (lord and lord[2] == 3 and D.MOB[lord[1]] and D.MOB[lord[1]].arena) then continue end
            local st = SV.enc[k]
            local alive = false
            if st and st.woke and not st.done then
                for id, held in st.ids do
                    if held.m[2] == 3 and core.mob_pos(id) ~= nil then alive = true end
                end
            end
            local inside = {}
            local a = L.AREAS[e.area]
            for p, s in SV.players do
                local x, _, z = core.player_pos(p)
                if x and s.cls > 0 and core.health(p) > 0 then
                    for _, r in a.rooms do
                        if x >= r[1] and x < r[3] + 1 and z >= r[2] and z < r[4] + 1 then
                            table.insert(inside, p)
                            break
                        end
                    end
                end
            end
            local shut = alive and #inside > 0
            local was = SV.arenas[k] and SV.arenas[k].shut
            SV.set_arena(k, e, shut)
            if shut and not was then
                for _, p in inside do SV.msg(p, `THE WAY BACK IS BARRED. {D.MOB[lord[1]].boss} MUST FALL`) end
            elseif was and not shut and not alive then
                for _, p in inside do SV.msg(p, "THE WAY BACK IS OPEN") end
            end
        end
    end
    -- A world stopped with a den shut has the wall in its ground: taken down
    -- at the start.
    core.event.on("core:world_ready", function()
        for k, e in L.ENC do
            local lord = e.members[1]
            if lord and lord[2] == 3 and D.MOB[lord[1]] and D.MOB[lord[1]].arena then
                for _, c in SV.arena_cells(e) do
                    for y = GROUND, GROUND + 2 do
                        if core.get_block(c[1], y, c[2]) == core.node_id("arpg_core:barrier") then
                            core.set_block(c[1], y, c[2], 0)
                        end
                    end
                end
            end
        end
    end)

    local stat_at, time_at, save_at, enc_at, npc_at, foes_at = 0, 0, 0, 0, 0, 0

    function server_step(dt: number)
        -- The sun held low, early in the morning: light enough to see the
        -- zones by, the braziers bright against it. What the sun burns off a
        -- creature (a point a second) is nothing to their thousand.
        if clock >= time_at then
            time_at = clock + 2
            core.set_time(0.33)
        end
        local list = core.players()
        if #list == 0 then
            if SV.was_anybody then
                SV.was_anybody = false
                SV.reset()
            end
            return
        end
        SV.was_anybody = true
        if clock >= npc_at then
            npc_at = clock + 5
            local had = next(SV.npc) ~= nil
            SV.spawn_npcs()
            if not had then
                for p in SV.players do
                    SV.tell_npcs(p)
                end
            end
        end
        local here = {}
        local keep = clock >= save_at
        if keep then
            save_at = clock + 5
        end
        local say = clock >= stat_at
        if say then
            stat_at = clock + 0.25
        end
        for _, p in list do
            here[p] = true
            local s = SV.players[p]
            if s == nil then
                s = SV.load(p)
                SV.players[p] = s
                SV.recompute(p, s)
                core.heal(p, 1000)
                s.mana = s.st.mana
                core.player_spawn(p, L.SPAWN[1], L.SPAWN[2], L.SPAWN[3])
                SV.send_list(p, "iv", s.inv, D.BAG)
                SV.send_list(p, "eq", s.eq, 10)
                for id, g in SV.ground do
                    tell(p, string.format("gi %d %.2f %d %.2f %s", id, g.x, g.y, g.z, g.code))
                end
                for q, t in SV.portals do
                    tell(p, string.format("tp %d %.2f %.2f %.2f %.2f %.2f %.2f", q, t.fx, t.fy, t.fz, t.tx, t.ty, t.tz))
                end
                SV.tell_npcs(p)
                tell(p, `mt {table.concat(s.mats, " ")}`)
                tell(p, `id {table.concat(s.idols, " ")}`)
                for _, g in D.GIVERS do
                    SV.tell_quest(p, s, g)
                end
                if s.cls == 0 then
                    tell(p, "pick")
                end
            end
            local px, py, pz = core.player_pos(p)
            if px ~= nil then
                SV.step_player(p, s, dt, px, py, pz)
                if say then
                    SV.tell_elites(p, s, px, py, pz)
                end
            end
            if keep and s.dirty then
                SV.save(s)
            end
            if say then
                tell(p, SV.stat_line(p, s))
            end
        end
        for p, s in SV.players do
            if not here[p] then
                SV.helper_gone(s)
                SV.save(s)
                SV.close_portal(p)
                SV.players[p] = nil
            end
        end
        if clock >= enc_at then
            enc_at = clock + 0.5
            SV.step_encounters()
            SV.step_arenas()
            SV.step_traps()
        end
        if clock >= foes_at then
            foes_at = clock + 5
            SV.quest_foes()
        end
        SV.keep_town_clear()
        SV.step_trap_fx()
        SV.step_portals()
        SV.step_proj(dt)
        SV.step_ground()
    end

    core.command("arpg", "<town|butcher|grave|emberwing|crypt|floor1|floor2|keeper|level N|gold [N]|idols [N]> -- quick jump or stats", "admin")
    core.event.on("core:command", function(ev)
        if ev.name ~= "arpg" then return end
        local w = string.split(string.gsub(ev.args, "^%s+", ""), " ")
        local verb = string.lower(w[1] or "")
        local p = ev.player
        local s = SV.players[p]
        if verb == "level" then
            if s == nil or s.cls == 0 then core.chat(p, "Pick a class first.") return end
            local want = math.clamp(math.floor(tonumber(w[2]) or 11), 1, D.MAX_LEVEL)
            while s.lvl < want do SV.give_xp(p, s, D.next_xp(s.lvl)) end
            core.notice(p, `Level {s.lvl} (sp {s.sp}, kp {s.kp}).`)
            return
        elseif verb == "gold" then
            if s == nil then return end
            local amt = math.max(1, math.floor(tonumber(w[2]) or 1000))
            s.gold += amt
            s.dirty = true
            core.notice(p, `+{amt} gold.`)
            return
        end
        if verb == "idols" then
            if s == nil then return end
            local n = math.clamp(math.floor(tonumber(w[2]) or 5), 1, D.POUCH)
            for k in D.IDOLS do
                s.idols[k] = math.min(D.POUCH, s.idols[k] + n)
            end
            s.dirty = true
            tell(p, `id {table.concat(s.idols, " ")}`)
            core.notice(p, `+{n} of each idol, in the pouch under the bag.`)
            return
        end
        local SPOTS: { [string]: { number } } = {
            town = { L.OX + 0.5, GROUND, L.OZ + 0.5 },
            floor1 = { L.CRYPT_DX + 86.5, 16, L.CRYPT_DZ + 59.5 },
            floor2 = { L.CRYPT_DX + 114.5, 14, L.CRYPT_DZ + 59.5 },
            keeper = { L.CRYPT_DX + 142.5, 12, L.CRYPT_DZ + 59.5 },
        }
        local KEYS: { [string]: string } = { butcher = "b1", grave = "a5", emberwing = "a10", crypt = "crypt" }
        local sp = SPOTS[verb]
        if sp then
            core.player_place(p, sp[1], sp[2], sp[3], 1, 0, 0)
            return
        end
        local akey = KEYS[verb]
        if akey and L.BY_KEY[akey] then
            local a = L.AREAS[L.BY_KEY[akey]]
            core.player_place(p, a.cx + 0.5, GROUND, a.cz + 0.5, 1, 0, 0)
            return
        end
        core.chat(p, "/arpg <town|butcher|grave|emberwing|crypt|floor1|floor2|keeper|level N|gold [N]|idols [N]>")
    end)
end

-- ===================================================== the player's machine

if drawing then
    -- The early morning's shade a little warmer and lighter: the braziers
    -- still bright against it, the streets readable (2026-12-08). core.world_glow is newer than some clients.
    if core.world_glow then core.world_glow(0.12, 0.1, 0.08) end
    core.engine_hud(false)   -- the globes and the belt instead of the hotbar and hearts

    local C = {}
    C.me = 1
    C.skill = 1
    C.held = false
    C.again = 0
    C.rheld = false
    C.ragain = 0
    C.dest = nil :: { number }?
    C.chase = nil :: { number }?
    C.chase_left = 0
    C.chase_stop = D.REACH - 0.6
    C.path = {} :: { number }
    C.marks = {} :: { { x: number, y: number, z: number, left: number } }
    C.fx = {} :: { any }
    C.proj = {} :: { [number]: { kind: string, x: number, y: number, z: number, vx: number, vz: number } }
    C.ground = {} :: { [number]: { code: string, x: number, y: number, z: number, it: Item? } } -- id -> { code, x, y, z, it }
    C.npcs = {} :: { [number]: { kind: string, x: number, y: number, z: number } }         -- id -> { kind, x, y, z }
    C.portals = {} :: { [number]: { [string]: number } }      -- owner -> { fx, fy, fz, tx, ty, tz, born }
    C.shutting = {} :: { { [string]: number } }               -- closed portals still shutting: { ..., shut }
    C.elites = {} :: { { number } }
    C.inv, C.eq, C.stash = {} :: { [number]: Item? }, {} :: { [number]: Item? }, {} :: { [number]: Item? }
    C.stock = {} :: { [number]: { price: number, code: string, it: Item? } }
    C.stat = { hp = 20, max_hp = 20, mana = 10, max_mana = 10, xp = 0, next = 80, level = 1, gold = 0, lpot = 0,
               mpot = 0, tp = 0, cls = 0, sp = 0, kp = 0 }
    C.sheet = {} :: { [string]: number }
    C.ranks = { 0, 0, 0, 0, 0 }
    C.panel = nil :: string?       -- "char", "skills" on the left, or nil
    C.bag_open = false
    C.shop = nil :: string?
    C.stash_open = false
    C.wp_open = false
    C.wps = 1
    C.picking = false
    C.target = nil :: { any }?      -- { frac, rank, name }
    C.banner, C.banner_left = "", 0
    C.notice, C.notice_left = "", 0
    C.nomana_left = 0
    C.zone = -1
    C.ctrl = false
    C.regions = {} :: { Region }      -- what the last frame drew that a click can hit
    C.hover = nil :: Region?       -- the region under the mouse
    C.anim_left = nil :: number?
    C.hall = nil :: boolean?
    C.mats = { 0, 0, 0, 0, 0, 0, 0, 0 }
    C.idols = {} :: { number }
    C.q = {} :: { [string]: { number } }      -- giver -> { quest, state, count }
    C.sold = {} :: { [number]: { price: number, code: string, it: Item? } }
    C.tab = "buy"     -- the shop's: "buy", "back" (what was sold, to buy back) or "quest"
    C.used = { life = 0, mana = 0, tp = 0 }   -- when a belt slot was last used, for its flash
    C.target_id = 0   -- the creature being fought (or last struck), by the server's id
    C.helper = nil :: { number }?   -- the hireling seen: { id, x, y, z, life, max }
    C.hq = { 0, 0, 0, 0, 0, 0 }      -- hired, alive, life, max, the cost to hire, to raise
    C.hname = ""                     -- the hireling's name (D.HELPER_NAMES)
    C.heq = {} :: { [number]: Item? }   -- what it wears, by square

    local function decoded(code: string?): Item?
        return code and IT.decode(code)
    end

    heard = function(text: string)
        local w = words(text)
        local what = w[1]
        local n: { number } = {}
        for i = 2, #w do
            n[i - 1] = tonumber(w[i]) or 0
        end
        if what == "st" then
            local s = C.stat
            s.hp, s.max_hp, s.mana, s.max_mana, s.xp, s.next, s.level = n[1], n[2], n[3], n[4], n[5], n[6], n[7]
            s.gold, s.lpot, s.mpot, s.tp, s.cls, s.sp, s.kp = n[8], n[9], n[10], n[11], n[12], n[13], n[14]
        elseif what == "sh" then
            local keys = { "str", "dex", "vit", "ene", "dmin", "dmax", "def", "ias", "frw", "ls", "mf", "gf", "dr", "sk",
                           "crit", "fire", "life", "mana" }
            for i, k in keys do
                C.sheet[k] = n[i]
            end
        elseif what == "sk" then
            C.ranks = { n[1], n[2], n[3], n[4], n[5] }
        elseif what == "iv" then
            C.inv[n[1]] = decoded(w[3])
        elseif what == "anim" then
            core.player_clip(C.me, w[2])
            C.anim_left = n[2] or 0.5
        elseif what == "eq" then
            C.eq[n[1]] = decoded(w[3])
            D.wear(C.me, n[1], C.eq[n[1]])   -- this machine's own drawing of the body
        elseif what == "sx" then
            C.stash[n[1]] = decoded(w[3])
        elseif what == "shop" then
            local was = C.shop
            C.shop = if w[2] == "-" then nil else w[2]
            C.stock = {}
            if C.shop then
                C.bag_open = C.shop ~= "guard" or C.stat.cls == 1
                if C.shop ~= was then
                    -- The quest's tab first when there is one to take or hand in.
                    local q = C.q[C.shop :: string]
                    local def = q and D.QUESTS[C.shop :: string][q[1]]
                    C.tab = if C.shop == "guard" or (def and (q[2] == 2 or (q[2] == 0 and C.stat.level >= def.lvl)))
                            then "quest" else "buy"
                end
            end
        elseif what == "sp" then
            C.stock[n[1]] = { price = n[2], code = w[4], it = decoded(w[4]) }
        elseif what == "bb" then
            if w[2] == "-" then
                C.sold = {}
            else
                C.sold[n[1]] = { price = n[2], code = w[4], it = decoded(w[4]) }
            end
        elseif what == "hp" then
            C.helper = if #w >= 7 then { n[1], n[2], n[3], n[4], n[5], n[6] } else nil
        elseif what == "hq" then
            C.hq = { n[1], n[2], n[3], n[4], n[5], n[6] }
            C.hname = if w[8] and w[8] ~= "-" then w[8] else ""
        elseif what == "he" then
            C.heq[n[1]] = decoded(w[3])
        elseif what == "mt" then
            for k = 1, #D.MAT do
                C.mats[k] = n[k] or 0
            end
        elseif what == "id" then
            C.idols = n
        elseif what == "q" then
            C.q[w[2]] = { n[2], n[3], n[4] }
        elseif what == "qdone" then
            local it = decoded(w[4])
            C.banner, C.banner_left = "QUEST COMPLETE", 2.5
            C.notice, C.notice_left = `+{w[2]} GOLD  +{w[3]} EXPERIENCE  {if it then IT.name(it) else ""}`, 3
            table.insert(C.fx, { kind = "levelup", on_me = true, left = 1.4, life = 1.4 })
        elseif what == "stash" then
            C.stash_open = n[1] == 1
            if C.stash_open then
                C.bag_open = true
            end
        elseif what == "wpo" then
            C.wp_open = n[1] == 1
            if n[2] then
                C.wps = n[2]
            end
        elseif what == "pick" then
            C.picking = true
        elseif what == "picked" then
            C.picking = false
            C.banner, C.banner_left = D.CLASS[C.stat.cls] and D.CLASS[C.stat.cls].name or "", 2.5
        elseif what == "msg" then
            C.notice, C.notice_left = string.sub(text, 5), 2
        elseif what == "got" then
            if w[2] == "gold" then
                C.notice, C.notice_left = `{w[3]} GOLD`, 1.2
            elseif w[2] == "item" then
                local it = decoded(w[3])
                if it then
                    C.notice, C.notice_left = IT.name(it), 1.5
                end
            elseif w[2] == "mat" then
                local m = D.MAT[n[2]]
                C.notice, C.notice_left = if m then `+1 {m.name}` else "", 1.2
            else
                C.notice, C.notice_left = D.LOOSE_NAME[w[2]] or w[2], 1.2
            end
        elseif what == "gi" then
            C.ground[n[1]] = { code = w[6], x = n[2], y = n[3], z = n[4], it = decoded(w[6]) }
        elseif what == "gg" then
            C.ground[n[1]] = nil
        elseif what == "npc" then
            C.npcs[n[1]] = { kind = w[3], x = n[3], y = n[4], z = n[5] }
        elseif what == "tp" then
            -- Torn open now; the same one told again keeps its age.
            local was = C.portals[n[1]]
            local born = if was and was.fx == n[2] and was.fz == n[4] then was.born else clock
            C.portals[n[1]] = { fx = n[2], fy = n[3], fz = n[4], tx = n[5], ty = n[6], tz = n[7], born = born }
        elseif what == "tpx" then
            local was = C.portals[n[1]]
            if was then
                was.shut = clock
                table.insert(C.shutting, was)
            end
            C.portals[n[1]] = nil
        elseif what == "els" then
            C.elites = {}
            for i = 2, #w do
                local q = string.split(w[i], ",")
                table.insert(C.elites, { tonumber(q[1]) or 0, tonumber(q[2]) or 0, tonumber(q[3]) or 0,
                                         tonumber(q[4]) or 1 })
            end
        elseif what == "tgt" then
            C.target = if #w >= 5 then { n[1], n[2], table.concat(w, " ", 5) } else nil
            C.target_id = if C.target then n[3] else 0
        elseif what == "chase" then
            C.chase, C.chase_left = { n[1], n[2], n[3] }, 0.4
            C.chase_stop = n[4] or (D.REACH - 0.6)
            C.dest = nil
        elseif what == "unchase" then
            C.chase = nil
        elseif what == "goto" then
            C.dest, C.chase = { n[1], n[2], n[3] }, nil
        elseif what == "way" then
            C.path = {}
            for i = 2, #w do
                table.insert(C.path, tonumber(w[i]) or 0)
            end
        elseif what == "pj" then
            C.proj[n[1]] = { kind = w[3], x = n[3], y = n[4], z = n[5], vx = n[6], vz = n[7] }
        elseif what == "pp" then
            C.proj[n[1]] = nil
            local kind = w[6]
            if kind == "burst" or kind == "fire" then
                table.insert(C.fx, { kind = "pop", x = n[2], y = n[3], z = n[4], left = 0.45, life = 0.45 })
            end
        elseif what == "fx" then
            local kind = w[2]
            local v: { number } = {}
            for i = 3, #w do
                v[i - 2] = tonumber(w[i]) or 0
            end
            local life = ({ slash = 0.3, bash = 0.35, cleave = 0.4, cry = 0.6, nova = 0.5, blink = 0.5, leap = 0.5 })[kind]
                         or 0.3
            if kind == "blink" or kind == "leap" then
                table.insert(C.fx, { kind = "blink", x = v[1], y = v[2], z = v[3], left = 0.5, life = 0.5 })
                -- A leap says where it left; its "cleave" comes when it lands.
                if kind == "blink" then
                    table.insert(C.fx, { kind = "blink", x = v[4], y = v[5], z = v[6], left = 0.5, life = 0.5 })
                end
                -- Everybody sees it; only whoever it was stops walking where they
                -- were going -- a friend's leap stopped the whole party (2026-11-29).
                local mx, my, mz = core.player_pos(C.me)
                if mx and (mx - v[1]) ^ 2 + (my - v[2]) ^ 2 + (mz - v[3]) ^ 2 < 1.5 * 1.5 then
                    C.dest, C.chase, C.path = nil, nil, {}
                end
            else
                table.insert(C.fx, { kind = kind, x = v[1], y = v[2], z = v[3], left = life, life = life })
            end
        elseif what == "trap" then
            local kind = w[2]
            if kind == "fire" then
                table.insert(C.fx, { kind = "trapwarn", x = n[2], y = n[3], z = n[4], left = 1.4, life = 1.4 })
            elseif kind == "boom" then
                table.insert(C.fx, { kind = "boom", x = n[2], y = n[3], z = n[4], left = 0.9, life = 0.9 })
            elseif kind == "horde" then
                table.insert(C.fx, { kind = "ambush", x = n[2], y = n[3], z = n[4], left = 1.2, life = 1.2 })
            elseif kind == "spikes" then
                table.insert(C.fx, { kind = "spikes", x = n[2], y = n[3], z = n[4], dx = n[5], dz = n[6], left = 2.2,
                                     life = 2.2 })
            elseif kind == "frost" then
                table.insert(C.fx, { kind = "frost", x = n[2], y = n[3], z = n[4], left = 1.8, life = 1.8 })
            elseif kind == "gas" then
                table.insert(C.fx, { kind = "gas", x = n[2], y = n[3], z = n[4], left = 7.6, life = 7.6 })
            elseif kind == "shock" then
                local pts: { { number } } = {}
                for i = 2, #n - 1, 2 do table.insert(pts, { n[i], n[i + 1] }) end
                local _, py = core.player_pos(C.me)
                table.insert(C.fx, { kind = "shock", pts = pts, x = pts[1] and pts[1][1], y = py or GROUND,
                                     z = pts[1] and pts[1][2], left = 6.0, life = 6.0 })
            end
        elseif what == "zap" then
            table.insert(C.fx, { kind = "zap", a = { n[1], n[2], n[3] }, b = { n[4], n[5], n[6] },
                                 left = 0.3, life = 0.3, seed = math.random(1, 1000) })
        elseif what == "level" then
            C.banner, C.banner_left = `LEVEL {n[1]}`, 2.5
            table.insert(C.fx, { kind = "levelup", on_me = true, left = 1.4, life = 1.4 })
        elseif what == "nomana" then
            C.nomana_left = 1
        elseif what == "drank" then
            C.notice, C.notice_left = if w[2] == "life" then "+ LIFE" else "+ MANA", 0.8
            C.used[w[2]] = clock
            table.insert(C.fx, { kind = "drank_" .. w[2], on_me = true, left = 0.7, life = 0.7 })
        end
    end

    if not serving then
        core.event.on("core:net_message", function(ev)
            heard(ev.text :: string)
        end)
    end

    local function ask(text: string)
        if serving then
            asked(C.me, text)
        else
            core.net.send(0, text)
        end
    end

    local function ray_text(): string?
        local ox, oy, oz, dx, dy, dz = core.cursor_ray()
        if ox == nil then
            return nil
        end
        return string.format("%.3f %.3f %.3f %.4f %.4f %.4f", ox, oy, oz, dx, dy, dz)
    end

    -- ------------------------------------------------------------ the screen

    -- Where a point of the world is on the screen, as fractions like
    -- core.hud.text's, or nil behind the camera: the camera's eye is where the
    -- cursor's ray starts, and it looks down the way core.iso_view set.
    local YAW, PITCH, FOV = math.rad(135), math.rad(55), math.rad(40)
    local FWD = { math.cos(PITCH) * math.sin(YAW), -math.sin(PITCH), -math.cos(PITCH) * math.cos(YAW) }
    local RIGHT: { number }, UP: { number }
    do
        -- right = forward x world up, up = right x forward
        local rx, rz = -FWD[3], FWD[1]
        local l = math.sqrt(rx * rx + rz * rz)
        RIGHT = { rx / l, 0, rz / l }
        UP = { RIGHT[2] * FWD[3] - RIGHT[3] * FWD[2], RIGHT[3] * FWD[1] - RIGHT[1] * FWD[3],
               RIGHT[1] * FWD[2] - RIGHT[2] * FWD[1] }
    end
    local eye: { number }? = nil
    local aspect = 1.78

    local function project(x: number, y: number, z: number): (number?, number)
        if eye == nil then
            return nil, nil :: any
        end
        local vx, vy, vz = x - eye[1], y - eye[2], z - eye[3]
        local d = vx * FWD[1] + vy * FWD[2] + vz * FWD[3]
        if d < 0.5 then
            return nil, nil :: any
        end
        local t = math.tan(FOV / 2)
        local sx = (vx * RIGHT[1] + vy * RIGHT[2] + vz * RIGHT[3]) / (d * t * aspect)
        local sy = (vx * UP[1] + vy * UP[2] + vz * UP[3]) / (d * t)
        return 0.5 + 0.5 * sx, 0.5 - 0.5 * sy
    end

    -- A box on the screen, middle and size in the height's fractions (as
    -- core.hud.rect takes them), x in the width's; what a click on it does.
    -- core.hud.zoom (docs/MODDING.md), kept here too so that the regions
    -- clicks find are where their boxes were drawn.
    local Z = { x = 0.5, y = 0.5, k = 1.0 }
    local function zoom(x: number, y: number, k: number?)
        Z.x, Z.y, Z.k = x, y, if core.hud.zoom then k or core.hud.scale() else 1
        if core.hud.zoom then core.hud.zoom(Z.x, Z.y, Z.k) end
    end

    local function region(cx: number, cy: number, w: number, h: number, act: () -> (), tip: any)
        cx, cy, w, h = Z.x + (cx - Z.x) * Z.k, Z.y + (cy - Z.y) * Z.k, w * Z.k, h * Z.k
        table.insert(C.regions, { x0 = cx - w / 2 / aspect, x1 = cx + w / 2 / aspect, y0 = cy - h / 2,
                                  y1 = cy + h / 2, act = act, tip = tip })
    end

    local function region_at(mx: number, my: number): Region?
        for i = #C.regions, 1, -1 do
            local r = C.regions[i]
            if mx >= r.x0 and mx <= r.x1 and my >= r.y0 and my <= r.y1 then
                return r
            end
        end
        return nil
    end

    local function rarity_colour(it: Item): (number, number, number)
        local rc = D.RARITY[it.r]
        return rc[2], rc[3], rc[4]
    end

    -- An item's square: its picture for its rarity (framed and glowing the
    -- rarer it is), its kind's letters if the picture is not there.
    local function item_square(it: Item, cx: number, cy: number, size: number, dim: boolean)
        if core.hud.image(D.icon(it), cx, cy, size, size, if dim then 110 else 255) then
            return
        end
        local r, g, b = rarity_colour(it)
        core.hud.rect(cx, cy, size, size, r // 3, g // 3, b // 3, 255)
        core.hud.rect(cx, cy, size * 0.86, size * 0.86, 30, 26, 22, 255)
        local cat = D.CAT[D.BASES[it.b].cat]
        local k = if dim then 0.45 else 1
        core.hud.text(cx, cy, cat.icon, size * 0.36, 1, math.floor(r * k), math.floor(g * k), math.floor(b * k), 255)
    end

    -- What is not an item (a potion, the scroll, a material), on its square.
    local LOOSE_ICON = { lpot = "lpot", mpot = "mpot", tp = "tp", gold = "gold" } :: { [string]: string }
    local function loose_square(code: string, cx: number, cy: number, size: number)
        local what, n = IT.loose(code)
        local file = if what == "mat" then D.MAT[n].key else LOOSE_ICON[what or ""]
        core.hud.rect(cx, cy, size, size, 34, 29, 24, 255)
        if file then
            core.hud.image(D.pic(file), cx, cy, size, size, 255)
        end
    end

    local function panel_box(x0: number, y0: number, w: number, h: number, title: string)
        -- Grown from its side's edge, no taller than the screen.
        zoom(if x0 < 0.5 then 0 else 1, 0, math.min(core.hud.scale(), 0.98 / (y0 + h)))
        core.hud.rect(x0 + w / 2 / aspect, y0 + h / 2, w, h, 22, 18, 15, 235)
        core.hud.rect(x0 + w / 2 / aspect, y0 + 0.025, w, 0.05, 50, 38, 26, 255)
        core.hud.text(x0 + w / 2 / aspect, y0 + 0.025, title, 0.024, 1, 235, 200, 120, 255)
        -- A panel's whole box takes clicks, so nothing behind it walks.
        region(x0 + w / 2 / aspect, y0 + h / 2, w, h, function() end, nil)
    end

    -- A grid of squares of `list`, `cols` wide; a click does `act(k)`.
    local function item_grid(list: { [number]: any }, n: number, cols: number, x0: number, y0: number, cell: number,
                             act: (number) -> (), price: boolean?)
        for k = 1, n do
            local col, row = (k - 1) % cols, (k - 1) // cols
            local cx = x0 + (col + 0.5) * cell / aspect
            local cy = y0 + (row + 0.5) * cell
            core.hud.rect(cx, cy, cell * 0.94, cell * 0.94, 40, 34, 28, 255)
            local it = list[k]
            if it then
                local item = if price then it.it else it
                if item then
                    item_square(item, cx, cy, cell * 0.9, false)
                elseif it.code then
                    loose_square(it.code, cx, cy, cell * 0.9)   -- the alchemist's potions and scrolls
                end
                region(cx, cy, cell, cell, function() act(k) end, { item = item, code = it.code, price = it.price })
            end
        end
    end

    local function lines_of(tip: any): { { any } }
        local out: { { any } } = {}
        if tip.item then
            out = IT.lines(tip.item)
        elseif tip.code then
            local what = IT.loose(tip.code)
            out = { { D.LOOSE_NAME[what :: string] or "?", 230, 230, 230 } }
        elseif tip.text then
            for _, t in tip.text do
                table.insert(out, { t, 230, 230, 230 })
            end
        end
        if tip.price then
            table.insert(out, { `PRICE: {tip.price} GOLD`, 240, 200, 60 })
        elseif tip.item and C.shop and tip.sell then
            table.insert(out, { `SELLS FOR {math.max(1, IT.value(tip.item) // 4)} GOLD`, 240, 200, 60 })
        end
        return out
    end

    local function tooltip(tip: any, mx: number, my: number)
        local lines = lines_of(tip)
        if #lines == 0 then
            return
        end
        local size, gap = 0.019, 0.026
        local longest = 0
        for _, l in lines do
            longest = math.max(longest, #l[1])
        end
        local w = longest * size * 0.62 + 0.03
        local h = #lines * gap + 0.02
        local cx = math.clamp(mx + w / 2 / aspect + 0.01, w / 2 / aspect, 1 - w / 2 / aspect)
        local top = math.clamp(my - h - 0.01, 0.01, 1 - h)
        core.hud.rect(cx, top + h / 2, w, h, 12, 10, 8, 240)
        for i, l in lines do
            core.hud.text(cx, top + 0.01 + (i - 0.5) * gap, l[1], size, 1, l[2], l[3], l[4], 255)
        end
    end

    -- ------------------------------------------------------------ panels

    local BAG_W = 0.62
    local function draw_bag()
        local x0 = 0.98 - BAG_W / aspect
        local y0 = 0.1
        panel_box(x0, y0, BAG_W, 0.76, "INVENTORY")
        -- The paper doll.
        local slots = { { 0.1, 0.2, 0.1, 0.16 }, { 0.52, 0.2, 0.1, 0.16 }, { 0.31, 0.1, 0.08, 0.08 },
                        { 0.31, 0.22, 0.1, 0.13 }, { 0.1, 0.36, 0.08, 0.08 }, { 0.52, 0.36, 0.08, 0.08 },
                        { 0.31, 0.33, 0.1, 0.05 }, { 0.42, 0.1, 0.06, 0.06 }, { 0.2, 0.36, 0.06, 0.06 },
                        { 0.42, 0.36, 0.06, 0.06 } }
        for e, sl in slots do
            local cx, cy = x0 + sl[1] / aspect, y0 + sl[2]
            core.hud.rect(cx, cy, sl[3], sl[4], 44, 36, 30, 255)
            local it = C.eq[e]
            if it then
                item_square(it, cx, cy, math.min(sl[3], sl[4]) * 0.95, false)
                region(cx, cy, sl[3], sl[4], function() ask(`unequip {e}`) end, { item = it })
            else
                core.hud.text(cx, cy, D.EQ_NAME[e], 0.011, 1, 120, 110, 100, 255)
            end
        end
        local cell = 0.058
        item_grid(C.inv, D.BAG, 10, x0 + 0.02 / aspect, y0 + 0.42, cell, function(k)
            if C.ctrl then
                ask(`drop {k}`)
            elseif C.shop == "guard" and C.tab == "helper" then
                ask(`hgive {k}`)
            elseif C.shop then
                ask(`sell {k}`)
            elseif C.stash_open then
                ask(`stash {k}`)
            else
                ask(`equip {k}`)
            end
        end)
        for _, r in C.regions do
            if r.tip and r.tip.item and r.y0 >= y0 + 0.41 then
                r.tip.sell = true
            end
        end
        -- The pouch: each material, how many.
        local mcell = 0.06
        for k, m in D.MAT do
            local cx = x0 + (0.04 + (k - 0.5) * mcell * 1.2) / aspect
            local cy = y0 + 0.69
            core.hud.rect(cx, cy, mcell, mcell, 34, 29, 24, 255)
            core.hud.image(D.pic(m.key), cx, cy, mcell, mcell, if C.mats[k] > 0 then 255 else 70)
            if C.mats[k] > 0 then
                core.hud.text(cx + mcell * 0.3 / aspect, cy + mcell * 0.32, tostring(C.mats[k]), 0.014, 2, 255, 255,
                              255, 255)
            end
            region(cx, cy, mcell, mcell, function() end, { text = { m.name, "A MATERIAL. QUESTS ASK FOR IT." } })
        end
        -- The idols, on a strip under the panel: there only for who has one.
        local have = 0
        for _, c in C.idols do
            have += c
        end
        if have > 0 then
            local icell = (BAG_W - 0.03) / #D.IDOLS
            local cy = y0 + 0.76 + icell / 2 + 0.01
            core.hud.rect(x0 + BAG_W / 2 / aspect, cy, BAG_W, icell + 0.02, 22, 18, 15, 235)
            region(x0 + BAG_W / 2 / aspect, cy, BAG_W, icell + 0.02, function() end, nil)
            for k, idol in D.IDOLS do
                local cx, c = x0 + (0.015 + (k - 0.5) * icell) / aspect, C.idols[k] or 0
                core.hud.rect(cx, cy, icell * 0.92, icell * 0.92, 34, 29, 24, 255)
                core.hud.image(D.pic(`idol_{idol.key}`), cx, cy, icell * 0.92, icell * 0.92, if c > 0 then 255 else 70)
                if c > 0 then
                    core.hud.text(cx + icell * 0.42 / aspect, cy + icell * 0.3, tostring(c), 0.013, 2, 255, 255, 255, 255)
                end
                region(cx, cy, icell, icell, function()
                    if c > 0 then ask(`idol {k}`) end
                end, { text = { `IDOL: {idol.name}`, if idol.person then "CLICK: IT COMES, WITH ITS WARES."
                                                     else "CLICK: IT COMES TO FIGHT YOU." } })
            end
        end
        core.hud.text(x0 + 0.03 / aspect, y0 + 0.745, `GOLD  {C.stat.gold}`, 0.02, 0, 240, 200, 60, 255)
        core.hud.text(x0 + (BAG_W - 0.02) / aspect, y0 + 0.745, "CLICK: WEAR / SELL   {key:ctrl}+CLICK: DROP", 0.012, 2,
                      170, 160, 150, 255)
    end

    local LEFT_W = 0.62
    local function left_x0(): number
        return 0.02
    end

    -- Lines of text no wider than `width` characters.
    local function wrap(text: string, width: number): { string }
        local out: { string } = {}
        local line: string = ""
        for _, word in string.split(text, " ") do
            if #line + #word + 1 > width and line ~= "" then
                table.insert(out, line)
                line = word
            else
                line = if line == "" then word else line .. " " .. word
            end
        end
        if line ~= "" then table.insert(out, line) end
        return out
    end

    local function button(cx: number, cy: number, w: number, h: number, text: string, lit: boolean, act: () -> ())
        core.hud.rect(cx, cy, w, h, if lit then 120 else 50, if lit then 90 else 42, if lit then 40 else 34, 255)
        core.hud.rect(cx, cy, w - 0.006, h - 0.006, if lit then 90 else 36, if lit then 66 else 30,
                      if lit then 30 else 24, 255)
        core.hud.text(cx, cy, text, 0.016, 1, if lit then 255 else 200, if lit then 230 else 190,
                      if lit then 160 else 170, 255)
        region(cx, cy, w, h, act, nil)
    end

    -- A giver's quest: what they ask, how far it has come, what it pays, and
    -- the button to take it or hand it in.
    local function draw_quest(x0: number, y0: number, g: string)
        local tx = x0 + 0.04 / aspect
        local q = C.q[g] or { 1, 0, 0 }
        local def = D.QUESTS[g] and D.QUESTS[g][q[1]]
        if def == nil then
            core.hud.text(tx, y0 + 0.1, if g == "guard" then "THE WAY EAST IS NOT SAFE. MIND THE DEAD."
                          else "I HAVE NOTHING MORE TO ASK OF YOU. THANK YOU.", 0.016, 0, 210, 200, 180, 255)
            return
        end
        if C.stat.level < def.lvl then
            core.hud.text(tx, y0 + 0.1, "COME BACK WHEN YOU ARE STRONGER.", 0.016, 0, 210, 200, 180, 255)
            core.hud.text(tx, y0 + 0.135, `(LEVEL {def.lvl})`, 0.014, 0, 160, 150, 140, 255)
            return
        end
        core.hud.text(tx, y0 + 0.095, def.name, 0.022, 0, 255, 215, 90, 255)
        for i, l in wrap(def.text, 44) do
            core.hud.text(tx, y0 + 0.11 + i * 0.026, l, 0.0155, 0, 215, 205, 185, 255)
        end
        local c = if def.kind == "collect" then C.mats[def.what] else q[3]
        local line = D.quest_line(def, if q[2] == 0 and def.kind ~= "collect" then 0 else c)
        core.hud.text(tx, y0 + 0.27, line, 0.018, 0, if q[2] == 2 then 120 else 230, if q[2] == 2 then 255 else 230,
                      if q[2] == 2 then 120 else 230, 255)
        if def.kind == "collect" then
            core.hud.image(D.pic(D.MAT[def.what].key), x0 + (LEFT_W - 0.1) / aspect, y0 + 0.27,
                           0.06, 0.06, 255)
        end
        -- What counts: a kind is called by other names as the zones deepen
        -- (a skeleton is a bone archer further on), and all of them count.
        local kin = def.kind == "kill" and D.MOB[def.what] and D.MOB[def.what].names
        if kin then
            core.hud.text(tx, y0 + 0.292, `COUNTS: {table.concat(kin :: { string }, ", ")}`, 0.0125, 0, 170, 190,
                          220, 255)
        end
        local gold, xp = D.quest_pay(def)
        local r = D.RARITY[def.rar]
        core.hud.text(tx, y0 + 0.32, `REWARD: {gold} GOLD, {xp} EXPERIENCE, A {r[1]} ITEM`, 0.0145, 0, 240, 200,
                      60, 255)
        local bx, by = x0 + LEFT_W / 2 / aspect, y0 + 0.37
        if q[2] == 0 then
            button(bx, by, 0.26, 0.05, "ACCEPT", true, function() ask(`qaccept {g}`) end)
        elseif q[2] == 2 then
            button(bx, by, 0.26, 0.05, "COMPLETE", true, function() ask(`qturn {g}`) end)
        else
            core.hud.text(bx, by, "IN PROGRESS", 0.017, 1, 170, 170, 190, 255)
        end
    end

    -- The warden's HELPER tab: the hireling, its squares, hire or raise it.
    local function draw_helper(x0: number, y0: number)
        local tx = x0 + 0.04 / aspect
        local hq = C.hq
        if hq[1] == 0 then
            core.hud.text(tx, y0 + 0.1, "A SWORD FOR HIRE: IT FOLLOWS YOU, WEARS WHAT YOU HAND IT", 0.015, 0, 215, 205, 185, 255)
            core.hud.text(tx, y0 + 0.13, "AND FIGHTS BY ITS WEAPON. IT DRINKS YOUR LIFE POTIONS.", 0.015, 0, 215, 205, 185, 255)
            button(x0 + LEFT_W / 2 / aspect, y0 + 0.22, 0.34, 0.05, `HIRE ({hq[5]} GOLD)`, true, function() ask("hire") end)
            return
        end
        local alive = hq[2] == 1
        core.hud.text(tx, y0 + 0.095, if alive then `YOUR HELPER  LIFE {hq[3]} / {hq[4]}` else "YOUR HELPER HAS FALLEN",
                      0.019, 0, if alive then 160 else 255, if alive then 230 else 90, if alive then 160 else 80, 255)
        if C.hname ~= "" then   -- its name, on the right of the same line: a name, not translated
            core.hud.text(x0 + (LEFT_W - 0.04) / aspect, y0 + 0.095, C.hname, 0.022, 2, 255, 215, 90, 255)
        end
        if not alive then
            button(x0 + LEFT_W / 2 / aspect, y0 + 0.14, 0.34, 0.045, `RAISE ({hq[6]} GOLD)`, true, function() ask("hraise") end)
        end
        local names = { "WEAPON", "OFF HAND", "HEAD", "BODY", "HANDS", "FEET", "WAIST", "NECK" }
        for e = 1, 8 do
            local col, row = (e - 1) % 4, (e - 1) // 4
            local cx = x0 + (0.04 + (col + 0.5) * 0.13) / aspect
            local cy = y0 + 0.21 + row * 0.12
            core.hud.rect(cx, cy, 0.1, 0.1, 40, 34, 28, 255)
            local it = C.heq[e]
            if it then
                item_square(it, cx, cy, 0.095, false)
                region(cx, cy, 0.1, 0.1, function() ask(`htake {e}`) end, { item = it })
            else
                core.hud.text(cx, cy, names[e], 0.011, 1, 120, 110, 100, 255)
            end
        end
        core.hud.text(x0 + LEFT_W / 2 / aspect, y0 + 0.44, "CLICK YOUR ITEMS TO HAND THEM OVER - ITS SQUARES TO TAKE BACK",
                      0.0125, 1, 190, 180, 160, 255)
    end

    local function draw_shop()
        local x0, y0 = left_x0(), 0.1
        local g = C.shop :: string
        panel_box(x0, y0, LEFT_W, 0.5, D.GIVER_NAME[g] or "")
        -- The tabs: the wares, what was sold here (to buy back), the quest.
        local tabs = if g == "guard" and C.stat.cls == 1 then { { "quest", "QUEST" }, { "helper", "HELPER" } }
                     elseif g == "guard" then { { "quest", "QUEST" } }
                     else { { "buy", "BUY" }, { "back", "BUY BACK" }, { "quest", "QUEST" } }
        if g == "guard" and C.tab ~= "helper" then C.tab = "quest" end
        for i, t in tabs do
            local cx = x0 + (0.04 + (i - 0.5) * 0.18) / aspect
            local q = C.q[g]
            local def = q and D.QUESTS[g] and D.QUESTS[g][q[1]]
            local mark = t[1] == "quest" and def and
                         (if q[2] == 2 then " ?" elseif q[2] == 0 and C.stat.level >= def.lvl then " !" else "")
            button(cx, y0 + 0.075, 0.17, 0.04, t[2] .. (mark or ""), C.tab == t[1], function() C.tab = t[1] end)
        end
        if C.tab == "helper" then
            draw_helper(x0, y0 + 0.02)
        elseif C.tab == "quest" then
            draw_quest(x0, y0 + 0.02, g)
        elseif C.tab == "back" then
            item_grid(C.sold, 12, 8, x0 + 0.04 / aspect, y0 + 0.12, 0.068, function(k) ask(`rebuy {k}`) end, true)
            core.hud.text(x0 + LEFT_W / 2 / aspect, y0 + 0.47,
                          if next(C.sold) then "CLICK TO BUY BACK WHAT YOU SOLD" else "NOTHING SOLD YET", 0.014, 1,
                          190, 180, 160, 255)
        else
            item_grid(C.stock, 24, 8, x0 + 0.04 / aspect, y0 + 0.12, 0.068, function(k) ask(`buy {k}`) end, true)
            core.hud.text(x0 + LEFT_W / 2 / aspect, y0 + 0.47, "CLICK TO BUY - CLICK YOUR ITEMS TO SELL", 0.014, 1,
                          190, 180, 160, 255)
        end
    end

    local function draw_stash()
        local x0, y0 = left_x0(), 0.1
        panel_box(x0, y0, LEFT_W, 0.34, "STASH")
        item_grid(C.stash, D.STASH, 10, x0 + 0.02 / aspect, y0 + 0.07, 0.058, function(k) ask(`unstash {k}`) end)
    end

    local function draw_waypoints()
        local x0, y0 = left_x0(), 0.1
        panel_box(x0, y0, 0.5, 0.08 + #L.WPS * 0.06, "WAYPOINTS")
        for k, w in L.WPS do
            local known = bit32.btest(C.wps, bit32.lshift(1, k - 1))
            local cx, cy = x0 + 0.25 / aspect, y0 + 0.06 + k * 0.06
            core.hud.rect(cx, cy, 0.44, 0.05, if known then 50 else 30, if known then 44 else 28, 30, 255)
            core.hud.text(cx, cy, if known then w.name else "- - -", 0.02, 1, if known then 230 else 110,
                          if known then 220 else 110, if known then 200 else 110, 255)
            if known then
                region(cx, cy, 0.44, 0.05, function() ask(`wp {k}`) end, nil)
            end
        end
    end

    local function draw_char()
        local x0, y0 = left_x0(), 0.1
        local sh = C.sheet
        local c = D.CLASS[C.stat.cls]
        panel_box(x0, y0, LEFT_W, 0.62, "CHARACTER")
        local tx = x0 + 0.04 / aspect
        core.hud.text(tx, y0 + 0.08, `{c and c.name or ""}   LEVEL {C.stat.level}`, 0.022, 0, 235, 200, 120, 255)
        core.hud.text(tx, y0 + 0.115, `EXPERIENCE {C.stat.xp} / {C.stat.next}`, 0.016, 0, 200, 200, 200, 255)
        local names = { "STRENGTH", "DEXTERITY", "VITALITY", "ENERGY" }
        local keys = { "str", "dex", "vit", "ene" }
        for i, nm in names do
            local cy = y0 + 0.13 + i * 0.05
            core.hud.text(tx, cy, nm, 0.019, 0, 220, 210, 190, 255)
            core.hud.text(x0 + 0.34 / aspect, cy, tostring(sh[keys[i]] or 0), 0.019, 1, 255, 255, 255, 255)
            if C.stat.sp > 0 then
                local bx = x0 + 0.42 / aspect
                core.hud.rect(bx, cy, 0.035, 0.035, 80, 120, 60, 255)
                core.hud.text(bx, cy, "+", 0.024, 1, 255, 255, 255, 255)
                region(bx, cy, 0.035, 0.035, function() ask(`stat {i}`) end, nil)
            end
        end
        if C.stat.sp > 0 then
            core.hud.text(tx, y0 + 0.37, `{C.stat.sp} STAT POINTS TO SPEND`, 0.017, 0, 255, 220, 90, 255)
        end
        local rows = {
            `DAMAGE {sh.dmin or 0} - {sh.dmax or 0}`, `DEFENSE {sh.def or 0}`,
            `LIFE {C.stat.max_hp}   MANA {C.stat.max_mana}`,
            `ATTACK SPEED +{sh.ias or 0}%   FASTER RUN +{sh.frw or 0}%`,
            `LIFE STOLEN {sh.ls or 0}%   DAMAGE REDUCED {sh.dr or 0}%`,
            `MAGIC FIND +{sh.mf or 0}%   GOLD FIND +{sh.gf or 0}%`,
            `CRITICAL {sh.crit or 0}%   FIRE +{sh.fire or 0}   SKILLS +{sh.sk or 0}`,
        }
        for i, r in rows do
            core.hud.text(tx, y0 + 0.39 + i * 0.03, r, 0.016, 0, 200, 200, 210, 255)
        end
    end

    local function draw_skills()
        local x0, y0 = left_x0(), 0.1
        local c = D.CLASS[C.stat.cls]
        if c == nil then
            return
        end
        panel_box(x0, y0, LEFT_W, 0.56, "SKILLS")
        local tx = x0 + 0.04 / aspect
        for i, sk in c.skills do
            local cy = y0 + 0.02 + i * 0.1
            local rank = C.ranks[i] or 0
            local open = C.stat.level >= sk.lvl
            local col = if rank > 0 then 255 elseif open then 200 else 120
            core.hud.text(tx, cy, `{i}  {sk.name}`, 0.021, 0, col, col, math.floor(col * 0.85), 255)
            core.hud.text(tx, cy + 0.03, sk.text, 0.013, 0, 170, 170, 180, 255)
            core.hud.text(tx, cy + 0.055, if rank > 0 then `RANK {rank} (+{C.ranks[5] or 0})   {sk.cost} MANA`
                          elseif open then "NOT LEARNED YET" else `NEEDS LEVEL {sk.lvl}`, 0.014, 0, 150, 170, 255, 255)
            if C.stat.kp > 0 and open and rank < D.MAX_RANK then
                local bx = x0 + (LEFT_W - 0.06) / aspect
                core.hud.rect(bx, cy + 0.02, 0.035, 0.035, 80, 120, 60, 255)
                core.hud.text(bx, cy + 0.02, "+", 0.024, 1, 255, 255, 255, 255)
                region(bx, cy + 0.02, 0.035, 0.035, function() ask(`skill {i}`) end, nil)
            end
        end
        if C.stat.kp > 0 then
            core.hud.text(tx, y0 + 0.53, `{C.stat.kp} SKILL POINTS TO SPEND`, 0.017, 0, 255, 220, 90, 255)
        end
    end

    local function draw_picker()
        core.hud.rect(0.5, 0.5, 4, 2, 0, 0, 0, 170)
        core.hud.text(0.5, 0.2, "CHOOSE YOUR CLASS", 0.05, 1, 235, 200, 120, 255)
        for i, c in D.CLASS do
            local cx = 0.5 + (i - 2) * 0.36 / aspect * 1.1
            local cy = 0.5
            local hover = C.hover and (C.hover :: Region).cls == i
            core.hud.rect(cx, cy, 0.34, 0.4, if hover then 70 else 40, if hover then 55 else 32, 30, 245)
            core.hud.text(cx, cy - 0.15, c.name, 0.032, 1, 235, 200, 120, 255)
            core.hud.text(cx, cy - 0.09, `STR {c.str}  DEX {c.dex}`, 0.016, 1, 220, 210, 190, 255)
            core.hud.text(cx, cy - 0.06, `VIT {c.vit}  ENE {c.ene}`, 0.016, 1, 220, 210, 190, 255)
            for k, sk in c.skills do
                core.hud.text(cx, cy - 0.02 + k * 0.03, sk.name, 0.015, 1, 160, 180, 255, 255)
            end
            core.hud.text(cx, cy + 0.16, c.text, 0.0105, 1, 200, 200, 200, 255)
            region(cx, cy, 0.34, 0.4, function() ask(`class {i}`) end, nil)
            C.regions[#C.regions].cls = i
        end
    end

    -- ------------------------------------------------------------ the world

    local function ring(x: number, y: number, z: number, r: number, n: number, size: number,
                        cr: number, cg: number, cb: number)
        for i = 0, n - 1 do
            local a = i * 2 * math.pi / n
            core.render.box(x + math.cos(a) * r, y, z + math.sin(a) * r, size, size, size, cr, cg, cb, 255)
        end
    end

    -- A material on the ground: a small stone of its colour.
    local MAT_COLOUR = { { 130, 125, 120 }, { 150, 90, 50 }, { 225, 215, 185 }, { 170, 90, 255 }, { 230, 30, 50 },
                         { 90, 190, 255 }, { 255, 170, 40 }, { 40, 40, 50 } } :: { { number } }
    core.render.pass("arpg_game:world", 100, function()
        for _, m in C.marks do
            ring(m.x, m.y + 0.05, m.z, 0.2 + (0.5 - m.left), 10, 0.08, 120, 255, 120)
        end
        if C.chase then
            ring(C.chase[1], C.chase[2] + 0.05, C.chase[3], 0.7, 14, 0.08, 255, 50, 30)
        end
        for _, e in C.elites do
            local r, g, b = 90, 120, 255
            if e[4] == 2 then
                r, g, b = 255, 210, 60
            elseif e[4] == 3 then
                r, g, b = 255, 120, 30
            end
            ring(e[1], e[2] + 0.06, e[3], 0.8, 16, 0.07, r, g, b)
        end
        for _, b in C.proj do
            if b.kind == "arrow" then
                local l = math.sqrt(b.vx * b.vx + b.vz * b.vz)
                for k = 0, 3 do
                    local f = k * 0.18 / l
                    core.render.box(b.x - b.vx * f, b.y, b.z - b.vz * f, 0.08, 0.08, 0.08, 220, 200, 160, 255)
                end
            end
        end
        for _, g in C.ground do
            local bob = 0.3 + math.sin(clock * 3 + g.x) * 0.08
            local what = IT.loose(g.code)
            if what == "life" then
                core.render.box(g.x, g.y + bob, g.z, 0.35, 0.35, 0.35, 230, 30, 30, 255)
            elseif what == "mana" then
                core.render.box(g.x, g.y + bob, g.z, 0.35, 0.35, 0.35, 40, 80, 255, 255)
            elseif what == "gold" then
                core.render.box(g.x, g.y + 0.06, g.z, 0.3, 0.12, 0.3, 240, 200, 50, 255)
                core.render.box(g.x + 0.1, g.y + 0.16, g.z - 0.05, 0.15, 0.1, 0.15, 255, 225, 90, 255)
            elseif what == "mat" then
                local c = MAT_COLOUR[select(2, IT.loose(g.code))] or { 200, 200, 200 }
                core.render.box(g.x, g.y + 0.12 + bob * 0.3, g.z, 0.2, 0.2, 0.2, c[1], c[2], c[3], 255)
            elseif what then
                local r, gg, b = 200, 180, 120
                if what == "lpot" then
                    r, gg, b = 220, 30, 40
                elseif what == "mpot" then
                    r, gg, b = 50, 70, 240
                end
                core.render.box(g.x, g.y + 0.15, g.z, 0.22, 0.26, 0.22, r, gg, b, 255)
                core.render.box(g.x, g.y + 0.34, g.z, 0.08, 0.12, 0.08, 200, 190, 170, 255)
            elseif g.it then
                local r, gg, b = rarity_colour(g.it)
                core.render.box(g.x, g.y + 0.1, g.z, 0.45, 0.2, 0.3, r, gg, b, 255)
                if g.it.r >= 2 then
                    core.render.box(g.x, g.y + 1.2, g.z, 0.06, 2.2, 0.06, r, gg, b, 140)
                end
            end
        end
    end)

    -- The light of spells and blows (core.render.fx, the engine's effect
    -- shaders), after everything solid: added onto it, hidden by walls.
    local FX = {}
    FX.fire = { 255, 140, 40 }
    FX.ice = { 120, 200, 255 }
    FX.storm = { 150, 180, 255 }
    FX.gold = { 255, 200, 90 }
    FX.blade = { 255, 225, 180 }
    FX.arcane = { 180, 100, 255 }
    function FX.fx(kind: string, x: number, y: number, z: number, size: number, c: { number }, t: number, a: number?)
        core.render.fx(kind, x, y, z, size, c[1], c[2], c[3], a or 255, t)
    end
    core.render.pass("arpg_game:fx", 110, function()
        for _, b in C.proj do
            if b.kind ~= "arrow" then
                local l = math.sqrt(b.vx * b.vx + b.vz * b.vz)
                for k = 3, 1, -1 do   -- the trail first, the head over it
                    local f = k * 0.3 / l
                    FX.fx("glow", b.x - b.vx * f, b.y, b.z - b.vz * f, 0.5 - k * 0.08, FX.fire, k * 0.22)
                end
                FX.fx("flame", b.x, b.y, b.z, 0.5, FX.fire, 0)
                FX.fx("glow", b.x, b.y, b.z, 1.1, FX.fire, 0.3, 150)
            end
        end
        -- A town portal is a rift torn in the air at both ends (the engine's
        -- "rift": t 0..0.5 tearing open, 0.5 open, 0.5..1 shutting), its
        -- light on the ground round it, and a shock wave as it tears wide.
        local OPENING, CLOSING, HALF = 0.7, 0.8, 1.15
        local function rift(t: { [string]: number }, k: number, open: number)
            for _, p in { { t.fx, t.fy, t.fz }, { t.tx, t.ty, t.tz } } do
                local y = p[2] + HALF
                FX.fx("glow", p[1], y, p[3], 2.4, { 60, 110, 255 }, 0, math.floor(120 * open))
                FX.fx("rift", p[1], y, p[3], HALF, { 90, 150, 255 }, k)
                FX.fx("glow", p[1], y, p[3], 0.8, { 190, 170, 255 }, 0, math.floor(70 * open))
                FX.fx("ring", p[1], p[2], p[3], 1.3, { 90, 140, 255 }, 0.75 + 0.08 * math.sin(clock * 3), math.floor(160 * open))
                local age = clock - (t.born or -10)
                if age < OPENING * 1.6 and age > OPENING * 0.5 then
                    local w = (age - OPENING * 0.5) / (OPENING * 1.1)
                    FX.fx("ring", p[1], p[2] + 0.05, p[3], HALF * 2.6, { 120, 190, 255 }, w)
                    FX.fx("sparks", p[1], y, p[3], HALF * 0.9, { 180, 225, 255 }, w)
                end
            end
        end
        for _, t in C.portals do
            local age = clock - (t.born or -10)
            rift(t, 0.5 * math.min(age / OPENING, 1), math.min(age / OPENING, 1))
        end
        for i = #C.shutting, 1, -1 do
            local t = C.shutting[i]
            local k = (clock - t.shut) / CLOSING
            if k >= 1 then
                table.remove(C.shutting, i)
            else
                rift(t, 0.5 + 0.5 * k, 1 - k)
            end
        end
        local mx, my, mz = core.player_pos(C.me)
        for _, e in C.fx do
            local k = 1 - e.left / e.life
            if e.on_me and mx then
                e.x, e.y, e.z = mx, my, mz
            end
            if e.x == nil and e.a == nil then
                continue
            end
            if e.kind == "pop" then
                FX.fx("flame", e.x, e.y + 0.3, e.z, 0.6 + k * 2.2, FX.fire, k)
                FX.fx("ring", e.x, (e.y or 0) - 0.9, e.z, 2.6, FX.fire, k)
                FX.fx("sparks", e.x, e.y, e.z, 2.2, { 255, 200, 80 }, k)
            elseif e.kind == "nova" then
                FX.fx("frost", e.x, e.y, e.z, 6, FX.ice, k)
                FX.fx("ring", e.x, e.y, e.z, 6, { 200, 240, 255 }, k)
                FX.fx("glow", e.x, e.y + 1, e.z, 1.6, FX.ice, k, 160)
            elseif e.kind == "cry" then
                FX.fx("ring", e.x, e.y, e.z, 7, { 255, 160, 80 }, k)
                FX.fx("ring", e.x, e.y, e.z, 5, { 255, 220, 140 }, math.min(1, k * 1.3))
                FX.fx("glow", e.x, e.y + 1.4, e.z, 1.4, { 255, 170, 90 }, k)
            elseif e.kind == "cleave" then
                FX.fx("slash", e.x, e.y + 1, e.z, 2.4, FX.blade, k)
                FX.fx("ring", e.x, e.y, e.z, 3.2, { 255, 240, 200 }, k)
            elseif e.kind == "zap" then
                core.render.fx("bolt", e.a[1], e.a[2], e.a[3], 0.35, FX.storm[1], FX.storm[2], FX.storm[3], 255, k,
                               e.b[1], e.b[2], e.b[3])
                FX.fx("glow", e.b[1], e.b[2], e.b[3], 0.9, FX.storm, k)
                FX.fx("sparks", e.b[1], e.b[2], e.b[3], 0.8, { 200, 220, 255 }, k)
            elseif e.kind == "slash" or e.kind == "bash" then
                local big = if e.kind == "bash" then 1.5 else 1
                FX.fx("slash", e.x, e.y, e.z, 0.9 * big, FX.blade, k)
                FX.fx("sparks", e.x, e.y, e.z, 0.7 * big, if big > 1 then FX.gold else { 255, 240, 220 }, k)
            elseif e.kind == "blink" then
                FX.fx("vortex", e.x, e.y + 1, e.z, 1.2, FX.arcane, k)
                FX.fx("glow", e.x, e.y + 1, e.z, 1.4, FX.arcane, k, 180)
            elseif e.kind == "levelup" then
                FX.fx("ring", e.x, e.y, e.z, 2.5, FX.gold, k)
                FX.fx("vortex", e.x, e.y + 1, e.z, 1.3, FX.gold, k, 200)
                FX.fx("sparks", e.x, e.y + 1, e.z, 1.8, { 255, 230, 140 }, k)
            elseif e.kind == "trapwarn" then
                -- A ring closing in, the ground glowing hotter: get out.
                local beat = 0.5 + 0.5 * math.sin(clock * 18)
                FX.fx("ring", e.x, e.y + 0.05, e.z, 9 * (1 - k * 0.5), { 255, 60, 30 }, 0.3 + 0.4 * beat)
                FX.fx("glow", e.x, e.y + 0.2, e.z, 1 + 3 * k, { 255, 90, 20 }, 0.5, math.floor(120 + 120 * k))
                FX.fx("flame", e.x, e.y + 0.1, e.z, 0.5 + k, FX.fire, (clock * 2) % 1)
            elseif e.kind == "boom" then
                FX.fx("flame", e.x, e.y + 0.5, e.z, 2 + k * 5, FX.fire, k)
                FX.fx("ring", e.x, e.y + 0.05, e.z, 9, FX.fire, k)
                FX.fx("sparks", e.x, e.y + 1, e.z, 6, { 255, 200, 80 }, k)
                FX.fx("glow", e.x, e.y + 1.5, e.z, 5, { 255, 120, 30 }, k, 220)
            elseif e.kind == "shock" then
                -- The first second a faint flicker (step off), then crackling.
                local on = e.life - e.left > 1.0
                for i, q in e.pts do
                    local flick = 0.5 + 0.5 * math.sin(clock * 25 + i * 1.7)
                    if on then
                        FX.fx("ring", q[1], e.y + 0.05, q[2], 2.8, FX.storm, (clock * 3 + i * 0.3) % 1)
                        FX.fx("sparks", q[1], e.y + 0.3, q[2], 1.6, { 200, 225, 255 }, (clock * 4 + i * 0.2) % 1)
                        FX.fx("glow", q[1], e.y + 0.2, q[2], 1.8, FX.storm, 0.5, math.floor(90 + 120 * flick))
                    else
                        FX.fx("ring", q[1], e.y + 0.05, q[2], 2.8, { 120, 160, 255 }, 0.5,
                              math.floor(60 + 100 * flick))
                    end
                end
            elseif e.kind == "spikes" then
                -- A grey line warns for 0.7 s, then the spikes come up along
                -- it one patch after another (the server's timing).
                local age = e.life - e.left
                for i = 0, 7 do
                    local px, pz = e.x + e.dx * i * 1.3, e.z + e.dz * i * 1.3
                    local at = age - 0.7 - i * 0.16
                    if at < 0 then
                        FX.fx("ring", px, e.y + 0.05, pz, 2.2, { 200, 200, 210 }, 0.5, math.floor(80 + 60 * math.sin(clock * 20)))
                    elseif at < 0.4 then
                        FX.fx("slash", px, e.y + 0.6, pz, 1.4, { 235, 235, 245 }, at / 0.4)
                        FX.fx("sparks", px, e.y + 0.3, pz, 1.4, { 255, 255, 255 }, at / 0.4)
                    end
                end
            elseif e.kind == "frost" then
                local age = e.life - e.left
                if age < 0.9 then
                    FX.fx("ring", e.x, e.y + 0.05, e.z, 10, FX.ice, 0.4 + 0.3 * math.sin(clock * 16))
                    FX.fx("glow", e.x, e.y + 0.3, e.z, 2 + age * 3, FX.ice, 0.5, 160)
                else
                    local q = (age - 0.9) / 0.9
                    FX.fx("frost", e.x, e.y, e.z, 10, FX.ice, q)
                    FX.fx("ring", e.x, e.y, e.z, 10, { 220, 245, 255 }, q)
                end
            elseif e.kind == "gas" then
                for i = 0, 5 do
                    local a = i * 1.05 + clock * 0.4
                    local r = 1.2 + 1.8 * ((i * 0.37) % 1)
                    FX.fx("glow", e.x + math.cos(a) * r, e.y + 0.6 + 0.3 * math.sin(clock + i), e.z + math.sin(a) * r,
                          2.6, { 90, 220, 60 }, 0.5, math.floor(110 * math.min(1, e.left)))
                end
                FX.fx("ring", e.x, e.y + 0.05, e.z, 8, { 110, 230, 70 }, (clock * 0.7) % 1, 140)
            elseif e.kind == "ambush" then
                FX.fx("ring", e.x, e.y + 0.05, e.z, 4 + 8 * k, { 255, 60, 40 }, k)
                FX.fx("glow", e.x, e.y + 1, e.z, 3, { 255, 50, 30 }, k, 200)
            elseif e.kind == "drank_life" or e.kind == "drank_mana" or e.kind == "drank_at" then
                local c = if e.kind == "drank_mana" then { 70, 110, 255 } else { 255, 70, 60 }
                FX.fx("glow", e.x, e.y + 1, e.z, 1.3, c, k, 200)
                FX.fx("ring", e.x, e.y, e.z, 1.2, c, k)
            end
        end
    end)

    -- ------------------------------------------------------------ the HUD

    -- A globe of life or mana: rows of a circle, the full part from the
    -- bottom up, the rest dark.
    local function globe(cx: number, cy: number, r: number, full: number, cr: number, cg: number, cb: number)
        local rows = 28
        local h = 2 * r / rows
        core.hud.rect(cx, cy, 2 * r + 0.012, 2 * r + 0.012, 30, 24, 20, 230)
        for i = 0, rows - 1 do
            local y = cy + r - (i + 0.5) * h
            local half = math.sqrt(math.max(0, r * r - (y - cy) ^ 2))
            local lit = (i + 0.5) / rows <= full
            if lit then
                core.hud.rect(cx, y, 2 * half, h * 1.05, cr, cg, cb, 255)
            else
                core.hud.rect(cx, y, 2 * half, h * 1.05, cr // 5, cg // 5, cb // 5, 255)
            end
        end
    end

    -- A name over something in the world; one that would cover another goes
    -- below it, so a heap of drops reads as a list.
    local placed: { { number } } = {}
    local function label(x: number, y: number, text: string, size: number, r: number, g: number, b: number,
                         act: (() -> ())?, tip: any)
        local kk = core.hud.scale()
        local w = (#text * size * 0.62 + 0.012) * kk
        local h = size * 1.5 * kk
        local moved = true
        while moved do
            moved = false
            for _, q in placed do
                if math.abs(q[1] - x) * aspect < (q[3] + w) / 2 and math.abs(q[2] - y) < h then
                    y = q[2] + h + 0.002
                    moved = true
                end
            end
        end
        table.insert(placed, { x, y, w })
        zoom(x, y)
        w /= Z.k
        core.hud.rect(x, y, w, size * 1.5, 10, 8, 6, 200)
        core.hud.text(x, y, text, size, 1, r, g, b, 255)
        if act then
            region(x, y, w, size * 1.5, act, tip)
        end
        zoom(0.5, 0.5, 1)
    end

    core.hud.pass("arpg_game:hud", 100, function()
        aspect = core.hud.aspect()
        if aspect <= 0 then
            aspect = 1.78
        end
        local ox, oy, oz = core.cursor_ray()
        eye = if ox then { ox, oy, oz } else nil
        C.regions = {}
        placed = {}
        zoom(0.5, 0.5, 1)
        -- Rims round creatures (core.outline): the one being fought in gold,
        -- the one under the pointer in red (a town's person in pale gold),
        -- so it is plain what a click will strike and what is being struck.
        local under = if C.picking or C.hall then 0 else core.cursor_creature()
        if C.target_id ~= 0 then
            core.outline(C.target_id, 255, 200, 60, 3.5 + math.sin(clock * 8) * 0.8)
        end
        if C.helper then
            core.outline(C.helper[1], 90, 230, 120, 2.5)
        end
        if under ~= 0 and under ~= C.target_id and not (C.helper and under == C.helper[1]) then
            if C.npcs[under] then
                core.outline(under, 240, 225, 150, 2.5)
            else
                core.outline(under, 255, 70, 50, 3)
            end
        end
        local s = C.stat
        local mx, my = core.hud.mouse()

        -- The world's labels first, so a panel over them takes the click.
        local px, py, pz = core.player_pos(C.me)
        -- The walls in front of the player thinned (CUT_R), not under the
        -- hall's roof, where the eye is the body's own.
        if px and not C.hall then
            core.view_cut(px, py, pz, CUT_R)
        else
            core.view_cut(0, 0, 0, 0)
        end
        if px then
            for id, g in C.ground do
                if (g.x - px) ^ 2 + (g.z - pz) ^ 2 < 400 then
                    local sx, sy = project(g.x, g.y + 0.45, g.z)
                    if sx and sx > 0 and sx < 1 and sy > 0 and sy < 1 then
                        local what = IT.loose(g.code)
                        if g.it then
                            local r, gg, b = rarity_colour(g.it)
                            label(sx, sy, IT.name(g.it), 0.016, r, gg, b, function() ask(`pick {id}`)
                                C.dest = { g.x, g.y, g.z } end, { item = g.it })
                        elseif what == "lpot" or what == "mpot" or what == "tp" then
                            label(sx, sy, D.LOOSE_NAME[what], 0.014, 230, 230, 230, function() ask(`pick {id}`)
                                C.dest = { g.x, g.y, g.z } end, nil)
                        elseif what == "gold" then
                            label(sx, sy, `{select(2, IT.loose(g.code))} GOLD`, 0.014, 240, 200, 60, nil, nil)
                        elseif what == "mat" then
                            local m = D.MAT[select(2, IT.loose(g.code))]
                            label(sx, sy, m.name, 0.014, 255, 160, 90, nil, nil)
                        end
                    end
                end
            end
            -- Down in the crypt a floor's south and west walls (eight high)
            -- hide a strip along them from the camera: a body there is shown
            -- through the wall, a pale shape where it stands.
            if py < GROUND - 1 and eye then
                local vx, vy, vz = px - eye[1], py + 1 - eye[2], pz - eye[3]
                local d = math.sqrt(vx * vx + vy * vy + vz * vz)
                local _, _, _, hit = core.raycast(eye[1], eye[2], eye[3], vx / d, vy / d, vz / d, d)
                local sx, sy = project(px, py + 0.9, pz)
                if hit and hit < d - 0.8 and sx then
                    local h = 0.9 / (d * math.tan(FOV / 2))   -- the body's 1.8 in the screen's height
                    core.hud.rect(sx, sy + h * 0.1, h * 0.3, h * 0.75, 140, 200, 255, 90)
                    core.hud.rect(sx, sy - h * 0.4, h * 0.2, h * 0.2, 140, 200, 255, 110)
                end
            end
            if C.helper then
                local hh = C.helper :: { number }
                -- Where its body is drawn, not where "hp" put it a quarter of a
                -- second ago: the bar and the name went by jumps.
                local mx, my, mz = core.mob_pos(hh[1])
                local sx, sy = project(mx or hh[2], (my or hh[3]) + 2.1, mz or hh[4])
                if sx then
                    local f = math.clamp(hh[5] / math.max(1, hh[6]), 0, 1)
                    core.hud.rect(sx, sy, 0.09, 0.012, 40, 10, 10, 220)
                    core.hud.rect(sx - 0.045 / aspect * (1 - f), sy, 0.09 * f, 0.012, 90, 220, 110, 255)
                    if C.hname ~= "" then
                        core.hud.text(sx, sy - 0.018, C.hname, 0.012, 1, 170, 240, 170, 255)   -- a name: not translated
                    else
                        core.hud.text(sx, sy - 0.018, "HELPER", 0.012, 1, 170, 240, 170, 255)
                    end
                end
            end
            for _, n in C.npcs do
                local sx, sy = project(n.x, n.y + 2.3, n.z)
                if sx and (n.x - px) ^ 2 + (n.z - pz) ^ 2 < 900 then
                    local name = D.GIVER_NAME[n.kind] or ""
                    local q = C.q[n.kind]
                    local def = q and D.QUESTS[n.kind] and D.QUESTS[n.kind][q[1]]
                    if def and q[2] == 2 then
                        label(sx, sy - 0.035, "?", 0.03, 120, 255, 120, nil, nil)
                    elseif def and q[2] == 0 and C.stat.level >= def.lvl then
                        label(sx, sy - 0.035, "!", 0.03, 255, 215, 60, nil, nil)
                    end
                    label(sx, sy, name, 0.016, 220, 220, 160, nil, nil)
                end
            end
            for _, w in L.WPS do
                if (w.x - px) ^ 2 + (w.z - pz) ^ 2 < 100 then
                    local sx, sy = project(w.x + 0.5, GROUND + 0.8, w.z + 0.5)
                    if sx then
                        label(sx, sy, "WAYPOINT", 0.014, 140, 180, 255, nil, nil)
                    end
                end
            end
            if (L.STASH[1] - px) ^ 2 + (L.STASH[2] - pz) ^ 2 < 100 then
                local sx, sy = project(L.STASH[1] + 0.5, GROUND + 1.4, L.STASH[2] + 0.5)
                if sx then
                    label(sx, sy, "STASH", 0.014, 230, 200, 120, nil, nil)
                end
            end
            for owner, t in C.portals do
                for _, e in { { t.fx, t.fy, t.fz }, { t.tx, t.ty, t.tz } } do
                    if (e[1] - px) ^ 2 + (e[3] - pz) ^ 2 < 400 then
                        local sx, sy = project(e[1], e[2] + 2.6, e[3])
                        if sx then
                            label(sx, sy, if owner == C.me then "TOWN PORTAL" else "A TOWN PORTAL", 0.014, 140, 180,
                                  255, nil, nil)
                        end
                    end
                end
            end
            -- The zone, said on the way in.
            local a = L.AREAS[L.at(px, pz)]
            if a and a.zone ~= C.zone then
                C.zone = a.zone
                C.banner, C.banner_left = L.ZONE[a.zone], 2.5
            end
        end

        local r = 0.085
        local lx, rx, gy = 0.03 + r / aspect, 0.97 - r / aspect, 0.98 - r
        -- The globes and the belt grow from their bottom corners.
        zoom(0, 1)
        globe(lx, gy, r, math.clamp(s.hp / math.max(1, s.max_hp), 0, 1), 200, 20, 20)
        core.hud.text(lx, gy - r - 0.03, `{s.hp} / {s.max_hp}`, 0.024, 1, 255, 200, 190, 255)
        zoom(1, 1)
        globe(rx, gy, r, math.clamp(s.mana / math.max(1, s.max_mana), 0, 1), 40, 70, 230)
        core.hud.text(rx, gy - r - 0.03, `{s.mana} / {s.max_mana}`, 0.024, 1, 190, 210, 255, 255)
        -- The belt: a slot for each of the quick things, its key, how many,
        -- lit when used, the life potion's beating when life runs low.
        local function belt_slot(cx: number, cy: number, icon: string, key: string, n: number, used: number,
                                 cr: number, cg: number, cb: number, warn: boolean)
            local side = 0.08
            local flash = math.clamp(1 - (clock - used) / 0.4, 0, 1)
            local beat = if warn and n > 0 then 0.5 + 0.5 * math.sin(clock * 9) else 0
            local k = math.max(flash, beat)
            core.hud.rect(cx, cy, side + 0.012, side + 0.012, math.floor(60 + (cr - 60) * (0.35 + 0.65 * k)),
                          math.floor(50 + (cg - 50) * (0.35 + 0.65 * k)), math.floor(40 + (cb - 40) * (0.35 + 0.65 * k)),
                          255)
            core.hud.rect(cx, cy, side, side, 22, 18, 15, 245)
            core.hud.image(D.pic(icon), cx, cy, side * 0.92, side * 0.92, if n > 0 then 255 else 60)
            core.hud.rect(cx - side * 0.34 / aspect, cy - side * 0.34, 0.026, 0.026, 12, 10, 8, 230)
            core.hud.text(cx - side * 0.34 / aspect, cy - side * 0.34, key, 0.017, 1, 255, 235, 170, 255)
            core.hud.text(cx + side * 0.36 / aspect, cy + side * 0.3, tostring(n), 0.022, 2,
                          if n > 0 then 255 else 150, if n > 0 then 255 else 80, if n > 0 then 255 else 80, 255)
            region(cx, cy, side, side, function()
                ask(if key == "Q" then "drink life" elseif key == "R" then "drink mana" else "town")
            end, nil)
        end
        local low = s.hp < s.max_hp * 0.35
        local by = gy + r - 0.045
        zoom(0, 1)
        belt_slot(lx + (r + 0.06) / aspect, by, "lpot", "Q", s.lpot, C.used.life, 255, 70, 60, low)
        zoom(1, 1)
        belt_slot(rx - (r + 0.06) / aspect, by, "mpot", "R", s.mpot, C.used.mana, 80, 120, 255, false)
        belt_slot(rx - (r + 0.155) / aspect, by, "tp", "B", s.tp, C.used.tp, 200, 220, 255, false)

        -- The quests taken, under the zone's name: what each still wants
        -- (not under a panel on the left).
        zoom(0, 0)
        local qy = 0.075
        for _, g in (if C.shop or C.stash_open or C.wp_open or C.panel then {} else D.GIVERS) do
            local q = C.q[g]
            local def = q and D.QUESTS[g][q[1]]
            if def and q[2] >= 1 then
                local c = if def.kind == "collect" then C.mats[def.what] else q[3]
                core.hud.text(0.02, qy, def.name, 0.016, 0, 255, 215, 90, 255)
                core.hud.text(0.02, qy + 0.022, if q[2] == 2 then `DONE - BACK TO {D.GIVER_NAME[g]}`
                              else D.quest_line(def, c), 0.014, 0, if q[2] == 2 then 140 else 220,
                              if q[2] == 2 then 255 else 220, if q[2] == 2 then 140 else 220, 255)
                qy += 0.052
            end
        end

        -- The skills, the chosen one lit.
        zoom(0.5, 1)
        local c = D.CLASS[s.cls]
        if c then
            local w = 0.22
            for i, sk in c.skills do
                local x = 0.5 + (i - 2.5) * (w + 0.01) / aspect
                local chosen = i == C.skill
                local rank = C.ranks[i] or 0
                local ok = rank > 0 and s.mana >= sk.cost
                core.hud.rect(x, 0.935, w, 0.06, if chosen then 120 else 40, if chosen then 90 else 34,
                              if chosen then 40 else 30, 220)
                core.hud.text(x, 0.925, `{i}  {sk.name}`, 0.015, 1, if ok then 255 else 130, if ok then 235 else 130,
                              if ok then 200 else 130, 255)
                core.hud.text(x, 0.95, if rank > 0 then `RANK {rank}  {sk.cost} MANA` else `LEVEL {sk.lvl}`, 0.012, 1,
                              150, 170, 255, 255)
            end
        end
        -- The experience bar between the globes, where they are grown to.
        local bx0, bx1 = (lx + (r + 0.02) / aspect) * Z.k, 1 - (1 - rx + (r + 0.02) / aspect) * Z.k
        zoom(0.5, 0.5, 1)
        local bw = (bx1 - bx0) * aspect
        core.hud.rect((bx0 + bx1) / 2, 0.985, bw, 0.008, 40, 36, 30, 230)
        local f = math.clamp(s.xp / math.max(1, s.next), 0, 1)
        if f > 0 then
            core.hud.rect(bx0 + (bx1 - bx0) * f / 2, 0.985, bw * f, 0.008, 230, 190, 60, 255)
        end
        zoom(0.5, 1)
        core.hud.text(0.5, 0.875, `LEVEL {s.level}`, 0.026, 1, 230, 190, 60, 255)
        core.hud.text(0.5, 0.845, `{s.gold} GOLD`, 0.02, 1, 240, 200, 60, 255)
        if s.sp > 0 or s.kp > 0 then
            core.hud.text(0.5, 0.815, `POINTS TO SPEND: {s.sp} STAT (C)  {s.kp} SKILL (K)`, 0.016, 1, 255, 220, 90, 255)
        end
        zoom(1, 0)
        core.hud.text(0.98, 0.03, "LMB WALK / ATTACK   RMB SKILL   {key:1}-{key:4} SKILL   {key:q} {key:r} POTIONS   {key:b} PORTAL   {key:i} BAG   {key:c} STATS   {key:k} SKILLS",
                      0.016, 2, 200, 200, 200, 200)
        zoom(0, 0)
        if C.zone >= 0 and px then
            local lvl = L.level_at(px, py, pz)
            core.hud.text(0.02, 0.03, if C.zone == 0 then L.ZONE[0] else `{L.ZONE[C.zone]}  -  LEVEL {lvl}`, 0.02,
                          0, 220, 210, 180, 255)
        end

        -- What is being fought.
        if C.target then
            local t = C.target
            local tr, tg, tb = 230, 230, 230
            if t[2] == 1 then
                tr, tg, tb = 120, 150, 255
            elseif t[2] == 2 then
                tr, tg, tb = 255, 215, 70
            elseif t[2] == 3 then
                tr, tg, tb = 255, 140, 40
            end
            zoom(0.5, 0)
            core.hud.rect(0.5, 0.05, 0.5, 0.035, 60, 10, 10, 220)
            if t[1] > 0 then
                core.hud.rect(0.5 - 0.25 / aspect * (1 - t[1]), 0.05, 0.5 * t[1], 0.035, 170, 20, 20, 255)
            end
            core.hud.text(0.5, 0.05, t[3], 0.018, 1, tr, tg, tb, 255)
        end

        if C.notice_left > 0 then
            zoom(0.5, 0.7)
            core.hud.text(0.5, 0.7, C.notice, 0.024, 1, 255, 230, 140, math.floor(255 * math.min(1, C.notice_left * 2)))
        end
        if C.banner_left > 0 then
            zoom(0.5, 0.25)
            core.hud.text(0.5, 0.25, C.banner, 0.06, 1, 255, 210, 80, math.floor(255 * math.min(1, C.banner_left * 2)))
        end
        if C.nomana_left > 0 then
            zoom(0.5, 0.74)
            core.hud.text(0.5, 0.74, "NOT ENOUGH MANA", 0.026, 1, 120, 150, 255,
                          math.floor(255 * math.min(1, C.nomana_left * 2)))
        end

        -- The panels.
        if C.shop then
            draw_shop()
        elseif C.stash_open then
            draw_stash()
        elseif C.wp_open then
            draw_waypoints()
        elseif C.panel == "char" then
            draw_char()
        elseif C.panel == "skills" then
            draw_skills()
        end
        if C.bag_open then
            draw_bag()
        end
        if C.picking and not C.hall then
            zoom(0.5, 0.5, 1)
            draw_picker()
        end
        C.hover = if mx then region_at(mx, my :: number) else nil
        if C.hover and C.hover.tip and mx then
            zoom(mx, my :: number)
            tooltip(C.hover.tip, mx, my :: number)
        end
    end)

    -- ------------------------------------------------------------ input

    -- The left button: walk to the ground under the cursor at once, and ask
    -- the server whether there is a creature or a thing there instead.
    local function click(fresh: boolean)
        local ray = ray_text()
        if ray == nil then
            return
        end
        local ox, oy, oz, dx, dy, dz = core.cursor_ray()
        if ox == nil then
            return
        end
        local fx, fy, fz = core.player_pos(C.me)
        local dist = ray_past_cut({ ox, oy, oz }, { dx, dy, dz }, if fx then { fx, fy, fz } else nil, 120)
        if dist ~= nil then
            local dest = { ox + dx * dist, oy + dy * dist, oz + dz * dist }
            C.dest = dest
            C.chase, C.path = nil, {}
            if fresh then
                table.insert(C.marks, { x = dest[1], y = dest[2], z = dest[3], left = 0.5 })
            end
        end
        ask(`move {ray}`)
    end

    local function over_ui(): any
        local mx, my = core.hud.mouse()
        return mx and region_at(mx, my :: number)
    end

    core.event.on("core:input", function(ev)
        C.me = ev.player
        local a = ev.action
        if C.hall and (a == "mouse_left" or a == "mouse_right") then
            -- Under the hall's roof the eye looks about: nothing to click.
            ev.cancel = true
            return
        end
        if a == "mouse_left" then
            ev.cancel = true
            local r = over_ui()
            if r then
                r.act()
                return
            end
            if C.picking then
                return
            end
            C.held, C.again = true, 0.15
            click(true)
        elseif a == "mouse_left_up" then
            C.held = false
        elseif a == "mouse_right" then
            ev.cancel = true
            local r = over_ui()
            if r then
                if r.tip and r.tip.item then
                    r.act()
                end
                return
            end
            local ray = ray_text()
            if ray ~= nil and not C.picking then
                ask(`cast {C.skill} {ray}`)
                -- Held, cast again as a held left button walks again: a bash
                -- wanted a click each time.
                C.rheld, C.ragain = true, 0.4
            end
        elseif a == "mouse_right_up" then
            C.rheld = false
        elseif a == "key_ctrl" then
            C.ctrl = true
        elseif a == "key_ctrl_up" then
            C.ctrl = false
        elseif a == "key_q" then
            ask("drink life")
        elseif a == "key_r" then
            ask("drink mana")
        elseif a == "key_b" then
            ask("town")
            C.used.tp = clock
        elseif a == "key_i" then
            C.bag_open = not C.bag_open
            if not C.bag_open and (C.shop or C.stash_open) then
                C.shop, C.stash_open = nil, false
                ask("close")
            end
        elseif a == "key_c" then
            C.panel = if C.panel == "char" then nil else "char"
        elseif a == "key_k" then
            C.panel = if C.panel == "skills" then nil else "skills"
        elseif a == "key_w" or a == "key_a" or a == "key_s" or a == "key_d" then
            C.dest, C.chase, C.path = nil, nil, {}
        elseif a == "key_1" or a == "key_2" or a == "key_3" or a == "key_4" then
            C.skill = tonumber(string.sub(a, 5)) :: number
        end
    end)

    -- ---------------------------------------------------------------- walking

    -- In the hall the eye's camera, outside the view from above; eased over
    -- 0.8 s each way, cut at the first frame.
    local hall_was: boolean? = nil

    function client_step(dt: number)
        do
            local x, y, z = core.player_pos(C.me)
            local inside = x ~= nil and (L.in_hall(x, y, z) or L.in_exit(x, y, z))
            if inside ~= hall_was or IDOLS.barrel.turned then
                local first = hall_was == nil
                hall_was = inside
                C.hall = inside
                IDOLS.barrel.turned = false
                if inside then
                    core.iso_view(0, 135, 55, 40, if first then 0 else 0.8)
                elseif IDOLS.barrel.yaw then      -- over the shoulder, to see who is speaking
                    core.iso_view(5.5, IDOLS.barrel.yaw, 13, 45, 0.8)
                else
                    core.iso_view(30, 135, 55, 40, if first then 0 else 0.8)
                end
            end
        end
        if C.rheld then
            C.ragain -= dt
            if C.ragain <= 0 then
                C.ragain = 0.4
                local ray = ray_text()
                if ray ~= nil and not C.picking and not over_ui() then
                    ask(`cast {C.skill} {ray}`)
                end
            end
        end
        if C.held then
            C.again -= dt
            if C.again <= 0 then
                C.again = 0.15
                if not over_ui() then
                    click(false)
                end
            end
        end
        C.chase_left -= dt
        if C.chase_left <= 0 then
            C.chase = nil
        end

        -- Towards the creature (to striking distance) or the point clicked,
        -- round what is in the way by the corners the server found ("way").
        local x, _, z = core.player_pos(C.me)
        local goal = C.chase or C.dest
        if x == nil or goal == nil then
            core.walk(0, 0)
            C.path = {}
        else
            while #C.path >= 2 and (C.path[1] - x) ^ 2 + (C.path[2] - z) ^ 2 < 0.16 do
                table.remove(C.path, 1)
                table.remove(C.path, 1)
            end
            local dx, dz = goal[1] - x, goal[3] - z
            local d = math.sqrt(dx * dx + dz * dz)
            local stop = if C.chase then C.chase_stop else 0.2
            if d <= stop then
                core.walk(0, 0)
                C.dest, C.path = nil, {}
            elseif #C.path >= 4 then
                core.walk(C.path[1] - x, C.path[2] - z)
            else
                core.walk(dx, dz, math.clamp(d - stop + 0.3, 0.3, 1))
            end
        end

        for _, b in C.proj do
            b.x += b.vx * dt
            b.z += b.vz * dt
        end
        for i = #C.marks, 1, -1 do
            C.marks[i].left -= dt
            if C.marks[i].left <= 0 then
                table.remove(C.marks, i)
            end
        end
        for i = #C.fx, 1, -1 do
            C.fx[i].left -= dt
            if C.fx[i].left <= 0 then
                table.remove(C.fx, i)
            end
        end
        C.banner_left -= dt
        C.notice_left -= dt
        if C.anim_left and C.anim_left > 0 then
            C.anim_left -= dt
            if C.anim_left <= 0 then
                core.player_clip(C.me, "")
            end
        end
        C.nomana_left -= dt
    end
end

function on_step(dt: number)
    clock += dt
    if serving then
        server_step(dt)
    end
    if drawing then
        client_step(dt)
    end
end
