#!/usr/bin/env python3
"""The last items that were drawn as their name in the slot: the stick
(mods/timber), the two buckets (mods/lakes), the palette brush (mods/palette),
the iron pick (mods/furnace) and the screwdriver (mods/screwdriver); the arm
pack (mods/armpack); the boat (mods/boats), the cart (mods/carts), and the
compass and the map (mods/maps); the shard (mods/relics); the flask and its
potions (mods/alchemy), one bottle in the colour of what is in it; the
bucket of milk (mods/animals); honey and honeycomb (mods/bees); bone meal
(mods/farm).

Drawn the way tools_pick.png is: a 16x16 picture doubled to 32 px, flat
colours lit on the top-left, and a dark outline round every shape. The iron
pick is tools_pick.png with its head recoloured, so the two picks are the same
tool in two metals.

    python3 tools/make_item_textures.py
"""
import os

from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
OUTLINE = (30, 24, 20)
WOOD = (205, 163, 121)

SHAPES = {
    # A lever: a red knob on a wooden handle leaning out of a stone base.
    "cinnabar_lever": (
        [
            "................",
            "...........RR...",
            "..........RHRr..",
            "..........RRrr..",
            "..........wrr...",
            ".........wwd....",
            "........wwd.....",
            ".......wwd......",
            "......wwd.......",
            ".....wwd........",
            "...ssswdsssss...",
            "..SLLLLLLLLLLS..",
            "..SssssssssssS..",
            "..SDDDDDDDDDDS..",
            "................",
            "................",
        ],
        {"R": (230, 40, 30), "H": (255, 170, 150), "r": (150, 24, 20), "w": (205, 163, 121), "d": (130, 92, 58),
         "s": (150, 150, 150), "S": (96, 96, 100), "L": (190, 190, 190), "D": (110, 110, 112)},
    ),
    # A torch: a stick with a flame on it, and the cinnabar one's in red.
    "torches_torch": (
        [
            "................",
            ".......f........",
            "......ff........",
            "......fYf.......",
            ".....fYYff......",
            ".....fYWYf......",
            ".....fYWYf......",
            "......fYf.......",
            "......kkkk......",
            ".......wd.......",
            ".......wd.......",
            ".......wd.......",
            ".......wd.......",
            ".......wd.......",
            ".......wd.......",
            "................",
        ],
        {"f": (240, 120, 20), "Y": (255, 205, 70), "W": (255, 250, 200), "k": (60, 44, 32),
         "w": (205, 163, 121), "d": (130, 92, 58)},
    ),
    "cinnabar_torch": (
        [
            "................",
            ".......f........",
            "......ff........",
            "......fYf.......",
            ".....fYYff......",
            ".....fYWYf......",
            ".....fYWYf......",
            "......fYf.......",
            "......kkkk......",
            ".......wd.......",
            ".......wd.......",
            ".......wd.......",
            ".......wd.......",
            ".......wd.......",
            ".......wd.......",
            "................",
        ],
        {"f": (150, 20, 16), "Y": (240, 50, 30), "W": (255, 170, 130), "k": (60, 30, 28),
         "w": (205, 163, 121), "d": (130, 92, 58)},
    ),
    # The arm pack: the metal pack, its lid and vents, and its two arms up from
    # the lid's corners to a claw each.
    "armpack_armpack": (
        [
            "................",
            ".oo..........oo.",
            ".o.o........o.o.",
            "..oj........jo..",
            "...a........a...",
            "...a........a...",
            "....a......a....",
            ".....j....j.....",
            "....kkkkkkkk....",
            "....GGGGGGGg....",
            "....GggggggW....",
            "....gddddddW....",
            "....ggggggrW....",
            "....gddddddW....",
            "....WWWWWWWW....",
            "................",
        ],
        {"o": (255, 140, 20), "j": (92, 94, 100), "a": (176, 182, 192), "k": (48, 52, 60),
         "G": (196, 202, 210), "g": (150, 156, 166), "W": (112, 118, 128), "d": (70, 74, 82),
         "r": (255, 120, 20)},
    ),
    # The boat from the side: a plank hull, its gunwale lighter, a seat inside.
    "boats_boat": (
        [
            "................",
            "................",
            "................",
            "................",
            "................",
            ".r............r.",
            ".rr....ss....rr.",
            ".Lrrrrrrrrrrrrl.",
            ".LPPPPPPPPPPPPl.",
            "..PppppppppppP..",
            "..LPPPPPPPPPPl..",
            "...ppppppppppp..",
            "....PPPPPPPP....",
            "................",
            "................",
            "................",
        ],
        {"r": (226, 180, 120), "s": (150, 104, 60), "L": (196, 140, 84), "l": (140, 92, 50),
         "P": (176, 120, 66), "p": (140, 92, 50)},
    ),
    # The cart from the side: an iron tub with a rim, on two wheels.
    "carts_cart": (
        [
            "................",
            "................",
            "................",
            "..RRRRRRRRRRRR..",
            "..GggggggggggW..",
            "..GgddgddgddgW..",
            "..GggggggggggW..",
            "..GgddgddgddgW..",
            "..GggggggggggW..",
            "..WWWWWWWWWWWW..",
            "...kk......kk...",
            "..kaak....kaak..",
            "..kaak....kaak..",
            "...kk......kk...",
            "................",
            "................",
        ],
        {"R": (220, 224, 232), "G": (196, 202, 210), "g": (150, 156, 166), "W": (112, 118, 128),
         "d": (96, 100, 110), "k": (48, 52, 60), "a": (130, 134, 142)},
    ),
    # The compass: an iron case, its face, a needle red to the north.
    "maps_compass": (
        [
            "................",
            "................",
            ".....GGGGGG.....",
            "....GWWWWWWg....",
            "...GWwwwwwwWg...",
            "...GWwwwrwwWg...",
            "...GWwwrrrwWg...",
            "...GWwwwkwwWg...",
            "...GWwwwswwWg...",
            "...GWwwsssWWg...",
            "...GWwwwwwwWg...",
            "....gWWWWWWg....",
            ".....gggggg.....",
            "................",
            "................",
            "................",
        ],
        {"G": (196, 202, 210), "g": (112, 118, 128), "W": (150, 156, 166), "w": (236, 232, 214),
         "r": (220, 40, 30), "k": (40, 40, 44), "s": (170, 170, 176)},
    ),
    # The map: a sheet of parchment, a coast, a river and a red cross.
    "maps_map": (
        [
            "................",
            "..pppppppppppp..",
            "..pPPPPPPPPPPp..",
            "..pPgggPPPbbPp..",
            "..pPggggPbbbPp..",
            "..pPgggbbbbPPp..",
            "..pPPgbbbPPPPp..",
            "..pPPbbPPrPrPp..",
            "..pPbbPPPPrPPp..",
            "..pPbPPPPrPrPp..",
            "..pPPPPPPPPPPp..",
            "..pPPggPPPPPPp..",
            "..pPgggPPPPPPp..",
            "..pPPPPPPPPPPp..",
            "..pppppppppppp..",
            "................",
        ],
        {"p": (180, 150, 100), "P": (232, 216, 170), "g": (110, 160, 80), "b": (80, 130, 200),
         "r": (200, 40, 30)},
    ),
    # A shard of a relic: a sliver of sea-green glass with a light in it.
    "relics_shard": (
        [
            "................",
            "................",
            ".........c......",
            "........cC......",
            ".......cCC......",
            "......cCwC......",
            ".....cCwCC......",
            ".....cCCCd......",
            "....cCCCCd......",
            "....cCCCd.......",
            "...cCCCdd.......",
            "...cCCdd........",
            "....cdd.........",
            "................",
            "................",
            "................",
        ],
        {"c": (90, 190, 170), "C": (120, 230, 205), "w": (230, 255, 250), "d": (50, 130, 120)},
    ),
    "timber_stick": (
        [
            "................",
            "................",
            "............ww..",
            "...........wW...",
            "..........wW....",
            ".........wW.....",
            "........wW......",
            ".......wW.......",
            "......wW........",
            ".....wW.........",
            "....wW..........",
            "...wW...........",
            "..wW............",
            "................",
        ],
        {"w": (226, 186, 140), "W": (170, 128, 86)},
    ),
    "lakes_bucket": (
        [
            "................",
            "................",
            "...hhhhhhhhhh...",
            "..h..........h..",
            "..h..........h..",
            "..mmmmmmmmmmmm..",
            "..mlllllllllsm..",
            "...mllllllllm...",
            "...mllllllssm...",
            "...mlllllllsm...",
            "....mlllllsm....",
            "....mllllssm....",
            "....mmmmmmmm....",
        ],
        {"h": (120, 124, 132), "m": (150, 156, 166), "l": (205, 210, 218), "s": (168, 174, 184)},
    ),
    "lakes_bucket_water": (
        [
            "................",
            "................",
            "...hhhhhhhhhh...",
            "..h..........h..",
            "..h..........h..",
            "..mmmmmmmmmmmm..",
            "..mbbbbbbbbbbm..",
            "...mllllllllm...",
            "...mllllllssm...",
            "...mlllllllsm...",
            "....mlllllsm....",
            "....mllllssm....",
            "....mmmmmmmm....",
        ],
        {"h": (120, 124, 132), "m": (150, 156, 166), "l": (205, 210, 218), "s": (168, 174, 184),
         "b": (64, 120, 200)},
    ),
    "screwdriver_screwdriver": (
        [
            "................",
            "............ss..",
            "...........sS...",
            "..........sS....",
            ".........sS.....",
            "........rR......",
            ".......rrR......",
            "......rrR.......",
            ".....rrR........",
            "....rrR.........",
            "...rR...........",
            "................",
        ],
        {"s": (214, 218, 226), "S": (150, 156, 166), "r": (200, 56, 48), "R": (140, 36, 32)},
    ),
    "palette_brush": (
        [
            "................",
            "............rr..",
            "...........rgr..",
            "..........rgbr..",
            "..........mbb...",
            ".........mm.....",
            "........wW......",
            ".......wW.......",
            "......wW........",
            ".....wW.........",
            "....wW..........",
            "...wW...........",
            "..wW............",
            "................",
        ],
        {"r": (214, 60, 52), "g": (80, 180, 70), "b": (70, 110, 220), "m": (180, 184, 192),
         "w": (226, 186, 140), "W": (170, 128, 86)},
    ),
}

# The flask (mods/alchemy): a round glass bottle with a cork, and what fills it
# up to the shoulder ("L" its liquid, "l" darker, "h" a glint). Empty, the
# liquid cells are the glass's own pale colour.
FLASK = [
    "................",
    "......kkkk......",
    "......kKKk......",
    ".......gg.......",
    ".......gg.......",
    "......gLLg......",
    ".....gLLLLg.....",
    "....gLhLLLLg....",
    "...gLhLLLLLLg...",
    "...gLLLLLLLlg...",
    "...gLLLLLLLlg...",
    "...gLLLLLLllg...",
    "....gLLLLllg....",
    ".....gggggg.....",
    "................",
    "................",
]
LIQUIDS = {
    "flask": ((205, 225, 230), (170, 195, 205)),
    "flask_water": ((70, 130, 220), (40, 90, 170)),
    "night_sight": ((80, 215, 230), (40, 150, 170)),
    "swiftness": ((240, 220, 90), (190, 160, 40)),
    "stoneskin": ((170, 120, 240), (120, 80, 190)),
    "mending": ((235, 80, 90), (170, 40, 55)),
    "haste": ((240, 150, 60), (190, 100, 30)),
    "water_breathing": ((60, 200, 160), (30, 140, 110)),
    "fire_resistance": ((245, 110, 40), (180, 60, 20)),
    "vigour": ((160, 225, 70), (105, 170, 35)),
}
# Cheese and a cake (mods/animals).
SHAPES["animals_cheese"] = ([
    "................",
    "................",
    "................",
    "........yy......",
    "......yyYYy.....",
    "....yyYYYYYy....",
    "..yyYYYYYYYYy...",
    "..oYYYYYYYYYYy..",
    "..oyyYYYYYYYYy..",
    "..oyyyyYYoYYYy..",
    "..ooyyyyyyYYYy..",
    "...oooyyyyyyYy..",
    "......oooyyyyy..",
    ".........ooooo..",
    "................",
    "................",
], {"y": (230, 190, 70), "Y": (250, 220, 110), "o": (190, 145, 45)})
SHAPES["animals_cake"] = ([
    "................",
    "................",
    "......r..r..r...",
    "....wwwwwwwwww..",
    "...wWWWWWWWWWWw.",
    "...wWWrWWWWrWWw.",
    "...wwwwwwwwwwww.",
    "...bbbbbbbbbbbb.",
    "...BBBBBBBBBBBb.",
    "...wWwWwWwWwWww.",
    "...bbbbbbbbbbbb.",
    "...BBBBBBBBBBBb.",
    "...bbbbbbbbbbbb.",
    "................",
    "................",
    "................",
], {"w": (225, 222, 215), "W": (250, 248, 242), "r": (210, 40, 50), "b": (170, 110, 60), "B": (195, 135, 80)})

# Blueprints (mods/blueprints): a rolled sheet, blank or drawn on in white.
_BP = [
    "................",
    "................",
    "..bbbbbbbbbbbb..",
    ".bBBBBBBBBBBBBb.",
    ".bBwwwwwwBBBBBb.",
    ".bBwBBBBwBBBBBb.",
    ".bBwBBBBwwwwwBb.",
    ".bBwBBBBBBBBwBb.",
    ".bBwwwwwwwwwwBb.",
    ".bBBBBBBBBBBBBb.",
    ".bBBBBBBBBBBBBb.",
    "..bbbbbbbbbbbbd.",
    "..............d.",
    "................",
    "................",
    "................",
]
SHAPES["blueprints_plan"] = (_BP, {"b": (40, 70, 140), "B": (60, 105, 190), "w": (225, 235, 250), "d": (30, 50, 100)})
SHAPES["blueprints_empty"] = ([r.replace("w", "B") for r in _BP], {"b": (40, 70, 140), "B": (60, 105, 190), "d": (30, 50, 100)})

# A parcel (mods/villagers): brown paper tied with string.
SHAPES["villagers_parcel"] = ([
    "................",
    "................",
    "................",
    "...pppppspppp...",
    "..pPPPPPsPPPPp..",
    "..pPPPPPsPPPPp..",
    "..pPPPPsSsPPPp..",
    "..ssssssSssssp..",
    "..pPPPPsSsPPPp..",
    "..pPPPPPsPPPPp..",
    "..pPPPPPsPPPPp..",
    "..pdddddsddddp..",
    "...pppppspppp...",
    "................",
    "................",
    "................",
], {"p": (150, 105, 60), "P": (190, 145, 95), "d": (160, 115, 70), "s": (235, 225, 200), "S": (250, 245, 230)})

# Bone meal (mods/farm): a heap of white powder ground out of a bone, a few
# grey grains in it and a light top-left.
SHAPES["farm_bone_meal"] = ([
    "................",
    "................",
    "................",
    "................",
    "................",
    ".......ww.......",
    ".....wwWWw......",
    "....wWWWwwg.....",
    "...wWWwwwgwwg...",
    "..wWwwgwwwwwgg..",
    "..wwwwwwgwwwwg..",
    ".gwwgwwwwwwgwgg.",
    ".ggggggggggggg..",
    "................",
    "................",
    "................",
], {"w": (226, 222, 206), "W": (250, 248, 238), "g": (176, 170, 152)})

# A bucket of milk (mods/animals): the bucket of water, white.
SHAPES["animals_milk"] = (SHAPES["lakes_bucket_water"][0], dict(SHAPES["lakes_bucket_water"][1], b=(245, 244, 236)))

for _name, (_l, _d) in LIQUIDS.items():
    SHAPES["alchemy_" + _name] = (FLASK, {"k": (150, 105, 60), "K": (190, 140, 85), "g": (215, 235, 240),
                                          "L": _l, "l": _d, "h": (250, 255, 255)})

# The hang glider (mods/glider): a red and white delta seen from above, its
# frame under it; the balloon (mods/balloon): the envelope in gores over its
# basket.
SHAPES["glider_glider"] = ([
    "................",
    ".......rr.......",
    "......rrrr......",
    ".....rrwwrr.....",
    "....rrwwwwrr....",
    "...rrwwwwwwrr...",
    "..rrwwwwwwwwrr..",
    ".rrrwwwwwwwwrrr.",
    "rrrrrrrttrrrrrrr",
    ".......tt.......",
    "......t..t......",
    ".....t....t.....",
    "....tttttttt....",
    "................",
    "................",
    "................",
], {"r": (205, 35, 30), "w": (236, 232, 222), "t": (140, 145, 152)})
# The Cloud Manta's glider (games/skies): the manta's swept wing in storm
# blue, pale inside, its leading edges a bolt's cyan, the tail behind.
SHAPES["glider_storm_glider"] = ([
    "................",
    ".......cc.......",
    "......cbbc......",
    ".....cbppbc.....",
    "....cbbppbbc....",
    "...cbbbppbbbc...",
    "..cbbbbppbbbbc..",
    ".cbbbbbppbbbbbc.",
    "cbbbbbbttbbbbbbc",
    ".bb...bttb...bb.",
    "......tbbt......",
    ".....t.bb.t.....",
    "....ttttbttt....",
    "........b.......",
    "........b.......",
    "................",
], {"c": (90, 215, 255), "b": (36, 46, 84), "p": (140, 158, 200), "t": (140, 145, 152)})
SHAPES["balloon_balloon"] = ([
    ".....yyrrrr.....",
    "...yyyrrryyyy...",
    "..ryyyrrryyyrr..",
    "..ryyyrrryyyrr..",
    ".rryyyrrryyyrrr.",
    ".rryyyrrryyyrrr.",
    ".rryyyrrryyyrrr.",
    "..ryyyrrryyyrr..",
    "...yyyrrryyyr...",
    ".....yrrry......",
    ".....l...l......",
    "......l.l.......",
    ".....bbbbbb.....",
    ".....bBbBbB.....",
    ".....bbbbbb.....",
    "................",
], {"y": (240, 195, 40), "r": (205, 40, 30), "l": (205, 190, 155), "b": (160, 115, 60), "B": (120, 82, 40)})

# The passport (mods/passport): a dark red booklet, a gold globe on its cover.
SHAPES["passport_passport"] = ([
    "................",
    "...rrrrrrrrr....",
    "...rRRRRRRRrp...",
    "...rRRRgRRRrp...",
    "...rRRgggRRrp...",
    "...rRgRgRgRrp...",
    "...rRgggggRrp...",
    "...rRgRgRgRrp...",
    "...rRRgggRRrp...",
    "...rRRRgRRRrp...",
    "...rRRRRRRRrp...",
    "...rRggggggrp...",
    "...rRRRRRRRrp...",
    "...rrrrrrrrrp...",
    "....pppppppp....",
    "................",
], {"r": (110, 20, 25), "R": (150, 30, 35), "g": (225, 180, 70), "p": (235, 228, 210)})

# The camera (mods/album): a black body, a silver top, its lens and flash.
SHAPES["album_camera"] = ([
    "................",
    "................",
    "................",
    "...ss....ff.....",
    "..sssssssssss...",
    "..bbbbbbbbbbbb..",
    "..bbbbLLLLbbbb..",
    "..bbbLlllLLbbb..",
    "..bbbLlhlLLbbb..",
    "..bbbLlllLLbbb..",
    "..bbbbLLLLbbbb..",
    "..bbbbbbbbbbbb..",
    "................",
    "................",
    "................",
    "................",
], {"b": (35, 35, 40), "s": (190, 192, 198), "f": (240, 240, 220), "L": (80, 82, 90),
    "l": (40, 60, 110), "h": (200, 220, 255)})

# The kart (mods/rewards): seen from the side, red, its driver's seat and
# two black wheels.
SHAPES["rewards_kart"] = ([
    "................",
    "................",
    "................",
    "................",
    "......ss........",
    "......ss........",
    "...rrrrrrrrrr...",
    "..rrRRRRRRRRrr..",
    ".rrrrrrrrrrrrrr.",
    ".rrrrrrrrrrrrrr.",
    "..ww.......ww...",
    ".wwww.....wwww..",
    ".wwhw.....wwhw..",
    "..ww.......ww...",
    "................",
    "................",
], {"r": (200, 40, 35), "R": (240, 90, 80), "s": (40, 40, 45), "w": (25, 25, 28), "h": (130, 130, 135)})

# Honey (mods/bees): the flask full of it, and a honeycomb, wax cells round
# their honey ("w" wax, "W" its light edge, "o" honey, "O" its glint).
SHAPES["bees_honey_bottle"] = (FLASK, {"k": (150, 105, 60), "K": (190, 140, 85), "g": (215, 235, 240),
                                       "L": (235, 160, 30), "l": (185, 110, 20), "h": (255, 230, 150)})
SHAPES["bees_honeycomb"] = ([
    "................",
    "................",
    "....WWWWWWW.....",
    "...WwoowoowW....",
    "..WwoOowoOowW...",
    "..WwooowooowW...",
    "..WwwwwwwwwwwW..",
    "..WwoowoowoowW..",
    "..WoOowoOowoOw..",
    "..WwoowoowoowW..",
    "..WwwwwwwwwwwW..",
    "...WwoowoowwW...",
    "....WwwwwwwW....",
    ".....WWWWWW.....",
    "................",
    "................",
], {"w": (215, 160, 50), "W": (240, 195, 90), "o": (230, 140, 20), "O": (255, 215, 110)})


# The world anchor (mods/helpers): a ring, a stock and two flukes, a cinnabar stone in the stock.
SHAPES["helpers_anchor"] = ([
    "................",
    "......iiii......",
    "......i..i......",
    "......iiii......",
    ".......ww.......",
    "...iiiirrwiiii..",
    "...dddddwwdddd..",
    ".......ww.......",
    ".......ww.......",
    ".i.....ww.....i.",
    ".ii....ww....ii.",
    ".wii...ww...iid.",
    "..wii..ww..iid..",
    "...wiiiwwiiid...",
    ".....wiiiid.....",
    "................",
], {"i": (150, 156, 168), "w": (205, 210, 220), "d": (92, 96, 108), "r": (220, 60, 40)})

METAL = {"g": (138, 144, 152), "w": (196, 202, 210), "d": (66, 70, 78), "b": (120, 78, 44), "c": (90, 230, 240), "o": (255, 150, 40)}
# The arena's guns (games/yafps), which have a bone and no model to render.
YAFPS = {
    "yafps_game_pistol": [
        "................", "................", "................", "...wwwwwwwww....",
        "...ggggggggggg..", "...gddddddddd...", "...ggggdgg......", "...bbbd..d......",
        "...bbbdddd......", "...bbb..........", "..bbb...........", "..bbb...........",
        "..bbb...........", "................", "................", "................"],
    "yafps_game_shotgun": [
        "................", "................", "................", "................",
        "................", "b....wwwwwwwwwww", "bbbbgggggggggggg", "bbbbgdddddddddd.",
        "bbbbbgg.bbbbbb..", "bb..bd..bbbbbb..", "....bb..........", "................",
        "................", "................", "................", "................"],
    "yafps_game_ssg": [
        "................", "................", "................", "................",
        "b...wwwwwwwwwww.", "bbbbggggggggggg.", "bbbbddddddddddd.", "bbbbggggggggggg.",
        "bbbbbgg.........", "bb..bd..........", "....bb..........", "................",
        "................", "................", "................", "................"],
    "yafps_game_chaingun": [
        "................", "................", "................", "...wgg..dd..dd.w",
        ".gggggggggggggg.", ".gddggdddddddddw", ".gggggggggggggg.", ".gddggdddddddddw",
        ".gggggggggggggg.", "...oo.dd..dd...w", "...bb...........", "..bbb...........",
        "..bb............", "................", "................", "................"],
    "yafps_game_plasma": [
        "................", "................", "................", "..wwwwwwwwww....",
        ".gggggggggggggw.", ".gdccccccccdgggw", ".gdccccccccdgggw", ".gggggggggggggw.",
        "...ddb.ddd......", "...bbb..........", "..bbb...........", "..bbb...........",
        "................", "................", "................", "................"],
}


def draw(rows, colours):
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    filled = set()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in colours:
                img.putpixel((x, y), colours[ch] + (255,))
                filled.add((x, y))
    # The outline: every empty cell beside a filled one, as the other items have.
    for x, y in list(filled):
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if 0 <= n[0] < 16 and 0 <= n[1] < 16 and n not in filled:
                img.putpixel(n, OUTLINE + (255,))
    return img.resize((32, 32), Image.NEAREST)


# A grey head's brightness k (0..1) to the material's colour, the highlights
# kept as highlights. Iron's is the one the iron pick has always had.
HEADS = {
    "iron": lambda k: (120 * k + 20, 132 * k + 18, 150 * k + 22),
    "gold": lambda k: (235 * k + 20, 190 * k + 14, 50 * k + 10),
    "diamond": lambda k: (80 * k + 16, 215 * k + 22, 210 * k + 24),
    "wood": lambda k: (150 * k + 10, 100 * k + 8, 52 * k + 6),
}


def recolour(kind, head):
    """tools_<kind>.png with its grey head in another material: the stone
    tools' pictures are every other material's."""
    # The hoe's stone picture is the one farm_hoe.png was before the wooden
    # hoe took that name.
    src = "tools_stone_hoe.png" if kind == "hoe" else f"tools_{kind}.png"
    img = Image.open(os.path.join(OUT, src)).convert("RGBA")
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = img.getpixel((x, y))
            grey = a > 0 and abs(r - g) < 12 and abs(g - b) < 14 and r > 60
            if grey:
                img.putpixel((x, y), tuple(int(c) for c in HEADS[head](r / 255.0)) + (a,))
    return img


def main():
    for name, (rows, colours) in SHAPES.items():
        draw(rows, colours).save(os.path.join(OUT, name + ".png"))
    for name, rows in YAFPS.items():
        draw(rows, METAL).save(os.path.join(OUT, "..", "..", "games", "yafps", "textures", name + ".png"))
    for kind in ("pick", "axe", "shovel", "sword", "hoe"):
        for head in HEADS:
            name = ("farm_hoe" if kind == "hoe" else f"tools_wood_{kind}") if head == "wood" \
                else f"furnace_{head}_{kind}"
            recolour(kind, head).save(os.path.join(OUT, name + ".png"))


if __name__ == "__main__":
    main()
