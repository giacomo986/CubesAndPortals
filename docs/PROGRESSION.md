# The progression

*[Leggi in italiano](PROGRESSION.it.md) · [Leia em português](PROGRESSION.pt.md)*

How a player grows in the sandbox and behind the portals, and why the numbers are what they are.
Written on 2026-12-09, after a review of the whole game: the sandbox's progression and the
portals' were two roads that asked nothing of each other, the metal tiers had holes (gold dug
nothing, diamond's level 3 was for nothing, copper had no tools), the jetpack flew without limit
for 7 iron ingots, monsters did not grow and the economy had taps with no bottom. This is how it
is now; where a number is an estimate not yet played by hand, it says so.

## The acts

One principle: **each act has a new material, a world that tests it and a reward that serves the
next act**.

| Act | Rough time | Where / portals' d | Material | What it opens | Monsters |
|---|---|---|---|---|---|
| 0. First steps | 0-30 min | the spawn, d 1 | wood, stone | table, bed, the first portal | base |
| 1. Copper and iron | 30 min-2 h | up to 600, d 1-3 | copper, iron | furnace, cart, village, the seven easy portals | up to 1.2x |
| 2. The deep | 2-5 h | 600-1200, d 4-6 | gold, diamond, cinnabar | the first keys, circuits, the still, oil | 1.2-1.4x |
| 3. Mastery | 5-10 h | 1200-1800, d 7-9 | obsidian, enchantments | all seven keys, the laboratory | 1.4-1.6x |
| 4. After l'Ospite | 10 h on | past 1500, d 10 | the worlds' tools | the front, the assault | up to 1.8x |

The times are estimates, to be measured by playing.

## The metals

| Tier | Level | Pick (speed) | Sword damage | Lasts | Armour (head/chest/legs/feet) |
|---|---|---|---|---|---|
| Wood | 0 | 2 | 3 | 59 | 1/3/2/1 |
| Stone | 1 | 5 | 4 | 131 | -- |
| **Copper** (new) | 1 | 6.5 | 4 | 190 | 2/4/3/1, 10 durability per unit |
| Iron | 2 | 9 | 5 | 250 | 2/6/5/2 |
| **Gold** | **2** (was 0) | 15 | 3 | **64** (was 32) | 2/5/3/1, **14** per unit (was 7) |
| Diamond | 3 | 12 | 6 | 1561 | 3/8/6/3 |

- **Copper** sits between stone and iron: mined with stone, 2-5 a block, and now it makes tools,
  armour, pumps, ducts and refineries.
- **Gold** is the "magic" metal: it digs like iron but wears fast; enchanted it **always** gets
  the tier paid for (never the one below) and twice the chance of a second enchantment.
- **Diamond's** level 3 has a purpose: **only diamond takes obsidian back**. Obsidian is made from
  **water poured on still lava** (a source: the caves' pools, a poured bucket), or from **a
  bucket of lava and one of water** on the table (two obsidian, the buckets come back empty), no
  longer from eight stone and a coal. Water on flowing lava (the Inferno's streams) makes
  **stone**, and so does lava poured where it touches water (`mods/lakes`, with a hiss). Lava and
  water the generator left side by side stay as they were: rock is made only when one of them
  arrives. It goes into the enchanting table (four) and the Inferno
  portal built by hand.
- **The deep** (`--world-depth`): veins below y 0 favour the rich ores the further down
  (diamond, gold, cinnabar, lapis), coal is rare and ruby is not there (it stays the peaks').
- The hollows' crystals stay level 1: their shards are wanted early (stoneskin, errands). Whether
  to make them level 3 is open (`mods/deep/init.luau:29`).

The copper tools' and armour's models and icons are the iron ones recoloured.

## Experience

- **Mining**: coal 1, **copper 0.5**, **iron 1**, **gold 2** (before, the three metals gave 0),
  cinnabar 2, lapis 3, diamond and ruby 5. **Killing**: 3 times the monster's multiplier (below).
- **Enchanting**: I-III cost L lapis and L levels. The cap stays III: an item keeps two bits per
  enchantment, an engine limit.
- **Repairing** (new, experience's sink): the enchanting table's **Repair** button mends the tool
  or armour piece in hand for 1 level per quarter of its durability spent (at least 1), no lapis.

## Flying

The jetpack (4 iron plates, 2 valves and 1 gold, see **Parts**) now **burns fuel**: a tank of up to 600 s of flight,
kept per player across worlds. It burns only in the air (not on the ground, not jumping). When it
runs low it takes from the bag by itself:

| Fuel | Seconds of flight |
|---|---|
| Fuel canister (`oil:fuel_canister`) | 240 |
| Biofuel canister (`oil:biofuel_canister`) | 240 |
| Bucket of lava (`fire:bucket_lava`), the bucket comes back empty | 90 |

Warnings at 15 and 5 s when the bag has nothing to burn; at zero the flight goes off and you fall.
A bar right of the hotbar shows what is left. A canister in hand, right click, loads it at once.
In creative, and in worlds that have neither lava nor canisters (the track), flight stays free.
Coal is not jetpack fuel, on purpose: the pack would eat the furnace's.

## Gravity

| What | Recipe | Numbers |
|---|---|---|
| Gravity panel | `iron glass iron / glass crystal-shard glass / iron glass iron`, 8 panels | light 13; 4 iron ingots, 4 glass and 1 shard for 8 |
| Gravity boots | `panel iron-boots panel / - crystal-shard -` | 2 points and 195 uses, as iron boots; they reach 32 blocks; 5 iron ingots, 1 glass and 1 and a quarter shards, when the panels are counted |

The shard (`deep:shard`) comes from the crystals of the deep hollows. Unlike the jetpack neither burns
anything: a panel takes you only where somebody put panels, and the boots only where there is a wall to
stand on. After 4 s with nothing under the soles the boots let go.

## Falls

| What | Recipe | Numbers |
|---|---|---|
| Cushioned boots | `feather iron-boots feather / wool - wool` | no fall costs anything; no armour and no wear; 4 iron ingots, 2 feathers, 2 wool |

A fall costs a point a block past the third, out of 20: from 8 blocks 5 points, from 23 a life. The boots take
the square of the armour's and of the gravity boots: it is one or the other.

## Oil

| What | Recipe (P iron plate, CP copper plate, G iron gear: see **Parts**) | Numbers |
|---|---|---|
| Well | -- | at most one per 512 square, about two in three; plains and desert; a reservoir from y 2 to 9-16, of radius 9-13, of some 2000-4000 cells (a pump reaches all of it, crude first), a seep and tar on the surface; an admin finds the nearest with `/oilwell` (`/oilwell tp` goes there) |
| Pump | `P gauge P / G bucket G / P valve P` | a bucket every 3 s; a coal, four buckets; pipe up to 96 down |
| Drill pipe | 3 P in a column, 8 pipes | right click the pump: one block further down |
| Duct | 3 CP in a row, 6 ducts | a network of up to 64 ducts; each joins only the ducts and machines beside it |
| Tank | `P glass P / glass valve glass / P glass P`, 2 tanks | glass, showing its level; 16 buckets a block, of water, lava, crude, milk, fuel or biofuel; tanks touching face to face are one tank of any shape (up to 512 blocks, one liquid, never mixed), filled from the bottom a layer at a time; a block broken loses what it held |
| Empty canister | `P P / P P`, 2 canisters | white; the refinery fills it, and whatever burns a canister (furnace, pump, refinery, jetpack, kart) gives it back |
| Refinery | `CP gauge CP / brick furnace brick / G coil G` | 1 bucket of crude and 2 empty canisters: 2 canisters and 1 bitumen in 8 s; the full canisters and bitumen come out in its last row; with a tank beside it the fuel is poured in there instead (no empty canisters needed: a tank already holding it first, an empty one only if none does), and a right click on that tank with an empty canister draws one off; it draws its crude from a tank beside it too; holds 8 buckets; a coal, two refines |
| Biofuel | crops in the refinery's first row: wheat and melon slice 1 point, pumpkin 4, melon 8 | 16 points (64 wheat, 4 canisters) and 1 empty canister: 1 biofuel canister and no bitumen in 8 s, when there is no crude; holds 64 points |
| Asphalt | bitumen and gravel (4) or bitumen and 2 cobblestone (2) | walked 1.3 times faster |

The pump draws crude and lava (using them up) and water (endless from a source with at least two
sources beside it). The furnace burns canisters and biofuel canisters too (16 smelts) and buckets of lava (24, the
bucket goes to the product row).

**To do**: real models for the pump, tank and refinery (textured cubes today), ducts that join their neighbours, a tank that
shows how full it is.

## Parts

What the machines are made of (`mods/parts`), each a step on the table before them:

| Part | Recipe (I iron ingot, C copper ingot) | Makes | In |
|---|---|---|---|
| Iron plate | `I / I` | 1 | pump, drill pipe, tank, jetpack |
| Copper plate | `C / C` | 1 | duct, refinery, valve, gauge |
| Iron gear | `- I - / I iron-plate I / - I -` | 2 | pump, refinery, valve |
| Copper coil | `- C - / C - C / - C -` | 1 | refinery |
| Valve | `- gear - / copper-plate I copper-plate` | 1 | pump, tank, jetpack (2) |
| Gauge | `glass / cinnabar / copper-plate` | 1 | pump, refinery |

A pump is 18 iron besides its bucket, 6 copper, a glass and a cinnabar; a refinery 6 iron, 10
copper, a glass and a cinnabar besides its furnace and bricks; a pair of tanks 12 iron, 4 copper and
4 glass; the jetpack 16 iron, 8 copper and a gold.

## Monsters

Every 300 nodes from the spawn is a **ring**. For zombies, runners, skeletons and the deep's
lurkers:

- health x (1 + 0.1 x ring), up to 1.8x; and by difficulty: easy 0.75, normal 1, hard 1.25;
- they strike more often: a blow every 1/(1 + 0.06 x ring) of their time, at most 0.65;
- the experience for killing one grows with it: 3 x its multiplier.

The runner hits for 4 (was 3, like the zombie, against its own comment). Damage by difficulty
stays the engine's (easy half, hard one and a half).

## Keys and the worlds' gifts

In survival the keys come from levels of d 4 or more (from about 900 nodes out), and the key's
goal says so. Each world's **first** level of d 4 or more gives, besides its chest, that world's
**gift**:

| World | Gift | The rare one (5% per step of d) |
|---|---|---|
| Track | 12 powered rails | a cart |
| Inferno | 3 buckets of lava | a diamond |
| Arena | a diamond helmet | a diamond chestplate (was iron) |
| Arpg | 2 mending and 2 stoneskin potions | two diamonds |
| Test chambers | a pocket door | four gold ingots |
| Backrooms | a backpack | two diamonds |
| Parkour | 4 fuel canisters | a jetpack |

## Economy

The taps closed:

| What | Before | Now |
|---|---|---|
| Siege | 5 rubies a defender even from an empty treasury | what the treasury pays, at most 5 |
| Caravan escort | paid beyond the treasury | at most what the treasury holds |
| Tools sold to workers (diamond: hoe/axe/pick/shovel) | 15/15/15/15 | 11/16/16/6 |
| Iron tools | 5 | 2 pick and axe, 1 shovel and hoe |
| Stone and wood tools | 2-3 | 1 |
| Copper tools | -- | 1 |
| Torches | 16 a ruby | 32 |
| Price of tools and torches | up to 2x with little stock | at most base, falling with stock; with 8 bundles in the chests the worker stops buying |
| Tower defense | full every game | full the first game every 20 minutes of its world, then a quarter and no diamonds |
| Sky islands | 6 iron, 3 crystals | 9 iron, 3 crystals (15 iron a diamond) |

The new sink: **the village crafter mends** the tool or armour in hand for rubies,
max(1, worth x share spent), worth wood and stone 1, copper 2, iron 3, gold 4, diamond 12; the
rubies go to the village's treasury.

Still open, to watch: sky crystals do not regrow but the islands are endless (5 crystals, a
diamond); a tool sold to a worker is worth the same worn or new.

## Goals

Twenty-five (were 21). New: **copper tools**, **iron armour**, **obsidian**, **fuel**; the key's
hint says where the land's keys are.

## To check by playing

None of this has been played by hand: it was checked by the type checker, by every world loading
(`tests/mods_smoke.sh`) and by scripted runs (the pump, tank, ducts and refinery chain; monsters'
health; the obsidian recipe). To try with a player: the jetpack in flight (when it burns, the
warnings, the bar), drilling by right click, the pump on water and lava, asphalt, the Repair
button, the crafter, enchanting gold, the tower defense after the 20 minutes, and the acts'
times.

## Where the numbers are

| What | File |
|---|---|
| Metal tools, fuels | `mods/furnace/init.luau` (`METALS`, `FUELS`) |
| Armour | `mods/armor/init.luau` |
| Ores, deep veins | `mods/ore/init.luau` |
| Experience, enchanting, repair | `mods/enchant/init.luau` |
| Monsters and rings | `mods/mobs/init.luau` (`RING`, `HARDER`) |
| Obsidian | `mods/infernoportal/init.luau` |
| Jetpack | `mods/jetpack/init.luau` |
| Gravity panel and boots | `mods/gravity/init.luau` |
| Falls and cushioned boots | `src/core/physics/fall.h`, `mods/falls/init.luau` |
| Oil | `mods/oil/init.luau` |
| Parts | `mods/parts/init.luau` |
| Portal rewards and gifts | `mods/gates/init.luau` (`REWARD`) |
| Prices, the crafter's repair | `mods/villagers/trade.luau` |
| Sieges, caravans | `mods/villagers/events.luau` |
| Tower defense | `games/defense/mods/defense_game/init.luau` |
| Sky islands | `games/skies/mods/skies/init.luau` |

Durabilities are written twice, in `mods/enchant` and in `mods/villagers/trade.luau` (the engine
does not tell an item's durability): whoever changes them in `furnace`, `tools` or `armor` changes
them there too.
