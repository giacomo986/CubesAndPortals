# Cubes and Portals

*[Leggi in italiano](README.it.md) · [Leia em português](README.pt.md)*

[![A video of the game](https://img.youtube.com/vi/mxA13AFd6OE/hqdefault.jpg)](https://www.youtube.com/watch?v=mxA13AFd6OE)

**[A video of the game](https://www.youtube.com/watch?v=mxA13AFd6OE)** · [the first one](https://www.youtube.com/watch?v=WdtsBnpiZpA)

**Contents**

- [Status](#status)
- [Platforms](#platforms)
- [Download](#download)
- [Building from source](#building-from-source)
- [Contributing](#contributing)
- [Add-ons](#add-ons)
- [Use of AI](#use-of-ai)
- [The game](#the-game)
  - [The plaza and its worlds](#the-plaza-and-its-worlds)
  - [The sandbox](#the-sandbox)
  - [The engine](#the-engine)
- [Playing and testing: reference](#playing-and-testing-reference)
  - [Controls](#controls)
  - [The title menu](#the-title-menu)
  - [Client (cnp_client)](#client-cnp_client)
  - [Server (cnp_server)](#server-cnp_server)
  - [Server administration](#server-administration)
  - [Tools](#tools)
  - [Tests](#tests)
- [Technology](#technology)
- [Documentation](#documentation)
- [License](#license)

A voxel sandbox written from scratch, where **portals are part of the engine**: a portal shows
another world, even one running on another server, and you walk through it without a loading
screen. From the spawn plaza, portals lead to worlds that are whole other games: a kart track, an
arena shooter, an isometric action RPG, portal puzzle chambers, the backrooms, a parkour course,
and a co-op assault. You can play alone or with others, and every world is made of Luau mods that
anyone can read and change.

This is a **collaborative project, open to contributions**: code, worlds, mods, texture packs,
translations, bug reports and playtesting are all welcome (see [Contributing](#contributing)).

The official languages are English, Italian and Brazilian Portuguese. The documentation (`docs/`,
the worlds' guides, the changelog) is in all three, and a change to one is made in all
three. [`docs/API.md`](docs/API.md) is generated from `src/script/api.luau` and is in English.
Code, comments, `TODO.md` and commit messages are in English. Issues and pull requests are welcome
in any of the three. The game itself is in the three languages too (`assets/lang/`: `en`, `it`,
`pt`): it starts in the system's language, and Options, Language changes it.

## Status

**Playable alpha.** There is a sandbox (an endless world with biomes, caves, villages with their
inhabitants and economy, animals and monsters, circuits, chess and cards), the seven worlds behind
the plaza's portals, the final laboratory, two more worlds after it, and multiplayer. Plenty is
still unfinished or rough: what is missing or broken is in [`TODO.md`](TODO.md), and what changed
in each release is in [`CHANGELOG.md`](CHANGELOG.md).

While the game is in alpha, a new version may not read the worlds saved by the previous one, or
play with its servers. The changelog says so whenever it happens.

## Platforms

| System | Packages | State |
|---|---|---|
| **Linux** x86_64 | `.tar.gz`, `.AppImage`, `.flatpak` | The main platform: the game is developed and tested here. The tarball needs glibc 2.38 or newer (Ubuntu 24.04, Fedora 39 and later) |
| **Windows** 10 or newer, x86_64 | `.zip` | Works, but has mostly been tested under wine. Known gaps: no stack dump on a crash, and a client that crashes takes its local server down without saving |
| **macOS** 11 or newer (Apple silicon) | `.dmg` | The package builds, but **has never been tried on a Mac** |
| **Android** 8 or newer, arm64 | `.apk` | New in 0.22: runs on a phone (tested on one, a Redmi with Android 16), with touch controls. Signed with a test key. See [docs/ANDROID.md](docs/ANDROID.md) |

The client needs a graphics card with **OpenGL 3.3**; on Linux it runs on X11, or on Wayland
through XWayland. The server (`cnp_server`) has no window and runs anywhere the rest does.
Reports from real Windows and macOS machines are especially welcome.

## Download

Ready-made packages are on the **[Releases](../../releases)** page. For every version (a `v*`
tag) GitHub Actions builds them for all three systems and publishes them as a pre-release.

- **Linux**: unpack the `.tar.gz` anywhere and run `./cnp_launcher`; or make the `.AppImage`
  executable (`chmod +x`) and run it; or install the Flatpak from its repository, which keeps it
  up to date (`flatpak update` brings each new release):

  ```sh
  flatpak install --user https://giacomo986.github.io/CubesAndPortals/cubes-and-portals.flatpakref
  ```

  The `.flatpak` file of each release installs too (`flatpak install --user <file>.flatpak`),
  but a Flatpak installed from a file is never updated: install it from the repository instead.
- **Windows**: unpack the `.zip` and double-click `cnp_launcher.exe`.
- **macOS**: open the `.dmg` and drag the app wherever you like.

Every package opens the **launcher**: Play starts the game; Versions keeps several versions side
by side (downloaded from the Releases page, each checked against the release's signed manifest
before it runs); Worlds plays a saved world, copying it first when a newer version opens it; Mods
shows, adds (drop a folder or a `.cnpmod` on the window, copied or linked), turns off and removes
mods, everywhere or per world; Paths opens your mods, your worlds and the game's log, and keeps more
folders of mods loaded in every world (a checkout of add-ons being worked on). A server that wants another version sends the game back to the launcher, which
starts that one. The game alone is `cnp_client` (`AppRun game`, `flatpak run … game`).

The packages are not signed. On the first run, Windows SmartScreen asks for confirmation ("More
info", then "Run anyway"); on macOS, right-click the app and choose Open.

**Updates.** The game checks for a new version by itself: when the title menu opens, it asks
GitHub for the latest release of this repository (that request is all it sends, nothing about
the player). If there is a newer one, a "New version …: download" button appears and opens the
Releases page; a Flatpak installed from the repository (above) is brought up to date by
`flatpak update` instead. Turn the check off in Options, Updates, or for a single run with
`--no-update-check`.

Saved worlds and options live in `~/.local/share/cubes-and-portals` and
`~/.config/cubes-and-portals` on Linux, in `~/.var/app/io.github.giacomo986.CubesAndPortals`
with the Flatpak, and in `%APPDATA%\cubes-and-portals` on Windows.

## Building from source

Every library the game uses (raylib, Luau, ENet, zstd, SQLite, Monocypher, flecs, Jolt) is in
`third_party/`, as a git submodule, and is built together with the game. You need **CMake 3.25+**
and a C++20 compiler (**GCC 13** or Clang). On Linux (Ubuntu/Debian):

```sh
sudo apt install build-essential cmake ninja-build git \
    libx11-dev libxrandr-dev libxinerama-dev libxcursor-dev libxi-dev libgl-dev libasound2-dev

git clone --recursive https://github.com/giacomo986/CubesAndPortals.git
cd CubesAndPortals
cmake -S . -B build -G Ninja
cmake --build build -j
./build/src/client/cnp_client
```

A clone made without `--recursive` can be completed with
`git submodule update --init --recursive`.

The build makes these programs:

| | |
|---|---|
| `build/src/launcher/cnp_launcher` | the launcher: versions, worlds, mods; what the packages open |
| `build/src/client/cnp_client` | the game: menus, saved worlds, multiplayer |
| `build/src/server/cnp_server` | a world for other players, without a window |
| `build/tools/cnp_modpack` | packs a mod into a single `.cnpmod` file |

A development build reads `mods/`, `games/` and `assets/` from the checkout, so run it from
there. The tests run with `ctest --test-dir build` (22 tests, about two minutes).

The players' packages are made by the scripts in `tools/dist/` and land in
`<build directory>/dist/`. The Windows package is cross-compiled **from Linux** with zig; the
macOS one has to be built **on a Mac**. All the details (CMake options, packages, versioning)
are in [`docs/BUILDING.md`](docs/BUILDING.md).

## Contributing

The project is open to everyone, and there are many ways to help:

- **play and report** bugs, crashes and anything confusing, by opening an issue: what happened,
  what you expected, your system and the game's version (bottom right of the title menu), and the
  log if you can;
- **translate**: a new language is a new file in `assets/lang/` (see `it.txt`);
- **make mods, worlds and texture packs**: see [`docs/MODDING.md`](docs/MODDING.md),
  [`docs/API.md`](docs/API.md) and [`docs/TEXTURE_PACKS.md`](docs/TEXTURE_PACKS.md); the Blender
  sources of the models are in [`assets/blender/`](assets/blender/README.md); a mod that adds to
  the game from outside it -- a species for the player, say -- can be tried as an add-on first, the
  way [CubesAndPortals-addons](https://github.com/giacomo986/CubesAndPortals-addons/blob/main/README.md) keeps the lizard man;
- **work on the engine**: [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) explains how the code is
  laid out and where a new feature goes; [`TODO.md`](TODO.md) lists what is missing.

How to propose a change:

1. for a large change (a new world, a change to the network protocol or the save format), open
   an issue first and talk it over;
2. a pull request does **one thing**, and its description says what changes, why, and how you
   tested it (in game and/or with `ctest`);
3. the code builds without new warnings and the tests pass;
4. new code looks like the code around it (names, comments, style), and the documentation of
   the part you touched is updated with it;
5. textures, models and sounds are your own or under a compatible licence, stated in a
   `CREDITS.md` in the mod's folder (like [`games/track/CREDITS.md`](games/track/CREDITS.md)).
   No names, trademarks or material from commercial games.

**Every contribution is accepted, as long as it is neither malicious nor messy.**

- *Malicious*: malware, backdoors, collecting players' data, code that hides what it does,
  material copied without the right to it, offensive content. Such a pull request is closed, and
  its author does not open others.
- *Messy*: huge pull requests that mix unrelated things, mass reformatting, dead code, changes
  without a description, a broken build, generated code nobody has read. Such a pull request is
  not rejected on principle: you will be asked to split it or tidy it up.

By contributing you agree that your contribution is distributed under the project's licence
(MIT).

## Add-ons

Skins, player species and other mods made outside the game live in their own repository,
**[CubesAndPortals-addons](https://github.com/giacomo986/CubesAndPortals-addons/blob/main/README.md)**, with ready examples to copy: a species, a world,
blocks, a creature, an item, a minigame, a texture pack, a kart part, a sound and a room.
The launcher fetches them by itself when it starts, and again when there are newer ones, and loads them in
every world: the species and the story's characters, not the examples. **Mods > Get the add-ons, examples
too** fetches those as well. Any of them is turned off on the Mods page; their folder taken away on Paths,
they stay away (the button brings them back).

**[The add-on guide](https://github.com/giacomo986/CubesAndPortals-addons/blob/main/GUIDE.md)** explains what you need (the game, an editor for Luau,
Blender, an image editor), what an add-on is (`mod.conf`, names, events, saved data), the steps
for each kind, how to try it in the game or from the command line, and how to send it.

## Use of AI

This project is developed with **extensive use of AI**, and says so openly:

- **Code, documentation and commit messages** are largely written by Claude (Anthropic), through
  Claude Code, under the direction of the project's maintainer, who decides what to build,
  plays the game and approves every change. Commits written this way say so with a
  `Co-Authored-By: Claude` line.
- **3D models, textures and nearly all the sounds** are generated by Python (and Blender) scripts
  in `tools/`, themselves written with AI: no assets are taken from other games.
- **The card deck's illustrations** and a few sounds are generated with ElevenLabs.

Contributions made with the help of AI are welcome on the same terms as any other: whoever opens
the pull request answers for it, has read, understood and tested it, and says so in the
description. A model's output pasted in without checking counts as messy.

## The game

### The plaza and its worlds

You start on a plaza. Around it, seven portals, each inside a structure that looks like the world
behind it (`mods/gates`), lead to seven worlds, all rooms of the same server (`tools/track.sh`,
or any world started from the title menu):

- **The track** (`games/track`): rigid-body karts (Jolt) with suspension and nitro, driven by the
  server from the player's keys. At a start line Space opens a menu: laps on your own, a three-lap
  race against driver bots, or one with the other players waiting there, from a random grid after a
  countdown, with a minimap of where everybody is; at the end the first three on the podium, the
  winner lifting a gold cup. Six timed tracks with leaderboards, one through the real
  Inferno (a race there goes on in both worlds: places, minimap, power-ups and the bots cross with you, and
  whoever is still in the Inferno when it ends is brought back to the podium at the finish), one with five loops and one with a portal for a shortcut. Track pieces like the stunt racers' (low, high and wide loops,
  wide-to-narrow adapters), and an editor to build new tracks: it offers the pieces that fit the
  open end, undoes, and closes the circuit by itself. Item boxes along the road (boost, bananas,
  green and red shells, the winged blue shell for the leader, star, lightning with the static it
  leaves, ink, and the bullet that flies you along the track), drifting with tyre marks, flames from the
  exhausts, and a garage (`/garage`) to choose colours and 14 parts of your kart. Hunger and
  experience carry over from the other worlds; driving costs no food, and a fast food in the
  paddock serves burgers, sandwiches, fries and sodas, at its counter or through its drive-through.
- **The Inferno** (`games/inferno`): scoria caves, flowing lava, fortresses, brutes, wraiths and
  cinders. You can also get there through an obsidian portal you build yourself.
- **The base** (`games/yafps`): a modern arena shooter with five weapons and waves of demons.
- **The wastes** (`games/arpg`): a point-and-click isometric action RPG. A town with merchants and
  a stash, three zones of areas and corridors, waypoints and a town portal, three classes with
  four skills each, levels, and normal, magic, rare, unique and set items that show on the
  character, with their animations; a painted picture for every item, richer the rarer it is;
  materials, quests from the town's people, buying back what was sold; the Butcher, and the
  crypt's Keeper with its way out in a room of its own. Guide in
  [`games/arpg/README.md`](games/arpg/README.md).
- **The test chambers** (`games/chambers`): nineteen portal puzzle chambers, a portal gun that
  grows with you, cubes, buttons, launch pads, sentries, light bridges, gels, a funnel and an angled
  panel.
- **The backrooms** (`games/backrooms`): three endless levels with stairs, pits, pools, slides,
  an endless suburb of identical empty houses over them, a hotel and a party with clowns that move
  only while you are not looking; rare crates hold the way back. Guide in
  [`games/backrooms/README.md`](games/backrooms/README.md).
- **The parkour course** (`games/parkour`): wall runs, bounces, slides, rolls and a rope gun.
  Guide in [`games/parkour/README.md`](games/parkour/README.md).

Four more games are in the rooms `platformer`, `shmup`, `defense` and `skies`, with gates on the
plaza: a platform game seen from the side (`games/platformer`), an arcade shooter flown from above
(`games/shmup`), a tower defense against waves of the other worlds' monsters, alone or together,
with turrets made of what you mined (`games/defense`), and the cloud world, islands without end with owl men's
villages and, at the end of the sky road, the Cloud Manta, which gives the storm glider
(`games/skies`).

And the two worlds of the story's newlyweds, in the rooms `cimitero` and `wasteland`: Lisandra's
cemetery, a third person action game with lost souls, a village stopped at 11:07 and the Celebrante's
cathedral ([`games/cimitero`](games/cimitero/README.md)), and Tobia's wasteland, a half-buried road
with raiders, a buggy with a harpoon turret, Tobia and his copies, and the Road Eater
([`games/wasteland`](games/wasteland/README.md)). The Shoal, the Lantern's sea of fog, is reached only by Vela's
ship ([`games/secca`](games/secca/README.md)).

**A house bigger inside** (`mods/pocket`). A pocket door (a door and a ruby in a ring of portal
frames) put down in a wall becomes a doorway onto a hall of your own, fifteen by fifteen and six
tall: build a hut of three by three round it and it is bigger inside than out. The halls are in a
room of their own, `pockets`, with every mod of the sandbox's, yours too; break the frame and the
door folds up, to open on the same hall wherever you put it down again. A village's mayor sells a
pocket hut ready-made; four pocket doors can be in use at once.

**A room of your own** (`mods/home`). Build a standing portal frame round a hole one wide and two
tall, right click it and pick "my room": the frame leads to a room that is yours alone, made the
first time you come near and kept in a file of its own beside the sandbox's. It starts as an open
wooden platform of 16 by 16 floating in the void, the door back out on it: what goes on it, and
how far it grows, is up to you. It sleeps a minute after you leave it and wakes when you come back
to the frame. Say "my room" of another frame and the way in moves there. A room made before this
was a whole world like the sandbox, and stays so.

**The seven keys** (`mods/keys`, the game's ending). The engineer who built the portals locked the
Host in the laboratory and split the lock into seven keys, one in each world, behind a trial. The
eighth portal on the plaza, a dark steel frame, leads to the **laboratory**
(`games/laboratorio`) and turns away anyone who has not held all seven keys. Each world is left
through an exit at the end of its trial, and each key waits on a golden pedestal beside it. In the
laboratory you mend Dado, the old assistant robot, and with him beat the Host with a little of
every world: portal gun, rifle, rope, valves under the lava, a torch in the dark, frost, and
finally a kart escape on a road that comes down. With three more keys, from the cemetery, the
wasteland and the lighthouse, you go back for the last act. After that the sandbox stays free, and
two more worlds open:

- **The front** (`games/front`): a battlefield in the style of the big team shooters, two bases
  and three points to take, red against blue, with bots and vehicles; each base has an airstrip
  its planes take off from. The gallery you choose a side in has the whole field in miniature
  under its glass floor, and the rocket launcher locks on to enemy vehicles through its glass sight.
- **The assault** (`games/assault`): the final co-op assault on Basoalth's dimension: four
  fortresses, a shop, allies and builders, a boss who grows into a giant, and an escape by jeep
  through a lava tunnel.

`ALL_OPEN = true` in `mods/keys/init.luau` unseals every world for everybody, to test without
winning anything: the ways out, the arches, the laboratory's gate, the front and the assault.
`false` is the game as it ships.

On the plaza, near 31 20 43, a little door in a hedge and a glass case in the ground
(`mods/garden`): through the glass a fenced garden east of the plaza is seen from above in
miniature; through the door you come out in it a sixteenth of your size, the grass blocks as big
as rooms and the hedge a cliff. Back in by the same tiny opening, in its wooden frame between two
mushrooms, out of the door as big as before.
Small, you walk as fast as your size makes you: the garden takes a minute or so to cross.
Ants file between their nest and the flowers, ladybirds wander, butterflies settle on the flowers:
at their true size, an ant is a dog to you there. A creature that walks through the little door
changes size as you do (a sixteenth going in, up to four times bigger coming out).
A saddle on a ladybird tames it and it carries you like a pony: ridden out through the little door it comes out as big as you do, over a metre long, and it waits, saddled, where you get off (Ctrl, or a right click on the ground; a right click on it to ride again).

### Difficulty, rules and goals

"Monsters" on the new-world page, or in a saved world's Edit page, picks how hard the sandbox is:
none (peaceful), few and weak (easy), as usual, many and strong (hard); `/difficulty` in play
(`cnp_server --difficulty`). Peaceful lets no creature that fights out and sends those about away,
and what only monsters leave is still found: a dungeon's quiet spawner leaves bones, flesh,
gunpowder and arrows now and then, the deep's altar gives its heart and shards unfought, villages
have no sieges. Easy halves a creature's blow, how many come out and hunger; hard adds half to all
three. The rules (`/rule`): keep the bag on death in a survival world, the sun moving, the weather
changing, hunger. The pause menu's **World** button shows all of it, with the weather, the hour and
the season, as buttons for an admin, and links the **goals**: 25 things to do, from the first wood
to every world's key, told as they are reached (`/page goals`).

### Trophies and the hidden portals

Twenty **trophies**, kept for every player across the whole server (`mods/trophies`): one for
each world behind a gate on the plaza, won coming back through it; one for each of five
**portals hidden** out on the land; the seven keys, each held once; eight worlds (Explorer);
and every hidden portal (Keeper of Secrets). `/page trophies` lists them, with a hint for those
not won and, for a hidden portal, which way from the spawn it is and about how far; `/trophies`
counts them.

The hidden portals stand where the seed's ground has room for them, within a few hundred steps
of the spawn: an **old well** with a rope down it and a tunnel at the bottom, an **arch on the
highest ground** round about that opens only in winter, a **frame with two lamps on the floor of a deep lake**, a **door
dug into a hillside**, and a **ring of standing stones** whose arch opens only at night. Each
leads to a place of its own straight over or under it -- an **island in the sky** where the
ground is low, a **cave of crystals** at the bottom of the world where it is not -- and whoever
gets there first wins its trophy, a diamond and five rubies. Their portal leads back.

The cups stand on **trophy shelves** you make (three planks under a gold ingot) and put down
wherever you like, in your own room or anywhere else: a right click on yours picks which of your
trophies it shows, and that one's cup, in its world's colour, stands on it; on somebody else's it
says which it is. Breaking a shelf takes its cup with it. An admin can send a player to a hidden
portal or into their room (`/trophies go`, `/trophies home`).

### Survival: the worlds scattered over the land

"Mode: Survival" on the title menu's new-world page (`cnp_server --survival` on the sandbox room,
`tools/track.sh --survival`) makes the same game without a plaza:

- **No plaza, a random spawn.** The ground is the noise everywhere; a player starts on dry, level
  land the seed picks up to 2500 from the middle, under open sky if there is any within 64. No
  catalogue (C), not even for the owner (`/perm creative owner` gives it back), and a death leaves
  the bag in a grave where it happened, drawn on the map (`mods/grave`).
- **Portals scattered over the land** (`mods/gates`): five cells of 256 in six have one, a gate in
  its world's look with an arch beside it for the way back and a row of ten lamps over it -- as many
  lit as its difficulty, 1 to 10, which grows a step every 300 nodes from the spawn. One of every
  world stands within 950 of the spawn, easy; the laboratory is 1500 to 2200 out, locked by the
  seven keys as on the plaza; the front and the assault, past 1500, open after the ending.
- **A level of its own behind each portal** (`mods/keys` gives each site a slot of its world):
  the parkour builds a course from its stations and new pieces (jumps, steps, pillars, bounce pads,
  slabs that give way), 3 + d of them, gaps sized to the body's jump; the backrooms an exit room
  48 + 24 d away, in Level 1's dark from d 4, the lights going out now and then from d 5; the track
  a closed circuit of its own (chicanes, a hill, a kicker by d) with three laps to beat; the arpg
  lands a path of 3 + d areas to a lair and its lord; the test chambers a copy of their row, a
  stretch of 2 + d / 2 chambers further along the harder it is; the arena, the Inferno's heart, the
  front and the assault scale their waves (with a twist each from d 4), guardians, health, bots and
  garrisons by d. Every level's way out is closed, near where it starts and hidden behind its own
  wall under a dark lamp; done, the wall falls, the lamp lights, and a doorway or the circuit
  itself brings the player back to it. Two sites of one world can be entered at once.
- **Rewards and keys.** Back at the portal, a chest holds what that world gives (rubies and rails
  from the track, gold and obsidian from the Inferno, arrows and armour from the arena, ...), 40%
  more for each step of d, a quarter of it for a level done before, now and then something rare. A
  world's key comes only from a level of d 4 or more, and that first level also gives the world's
  **gift**: powered rails from the track, buckets of lava from the Inferno, a diamond helmet from
  the arena, potions from the arpg, a pocket door from the chambers, a backpack from the
  backrooms, fuel canisters from the parkour.
- **Monsters that grow** (`mods/mobs`): every 300 nodes from the spawn, zombies, runners,
  skeletons and lurkers have a tenth more health (up to 1.8 times), strike more often and give more
  experience; easy and hard difficulty change their health too (0.75 and 1.25).
- **Directions** (`mods/villagers`): a villager now and then tells of the nearest portal, vaguely
  (what it looks like, which way, near or far, how those who went came back); a caravan, of one near
  the village it comes from; the mayor, for 2 + d rubies, exactly, with the way on the map. The
  portals seen go on the map, green once done.

### The sandbox

**The land.** An endless world: plains, deserts, tundra and mountains a few hundred blocks wide,
oceans and shallow seas with beaches, rivers that run to the sea, mountain lakes, gorges with a
stream at the bottom, caves that connect, ores in veins inside the stone, and a day/night cycle
with clouds you can fly over. Underground there are abandoned mines and crypts with chests, and a
stairway back up.

**Creatures that climb** (`mods/mobs`). Zombies go up a wall after you when you stand above it, and a faster kind, the runner, sprints, climbs and dives at you from seven nodes away.

**The cursed ghost** (`mods/ghost`). Rare, by night and in caves, and from afar only a shimmer in the air. If it reaches you it takes hold: it walks you towards the nearest drop or other monsters and throws things out of your bag, until it is struck off -- five blows, yours or other monsters'.

**Villages** (`mods/villages`, `mods/villagers`). A new world has cities (one to a cell of 2048 where the land allows it, up to 500 across, flats near the middle) joined by paved highways that cross mountains and bridge water, towns thick around the cities and villages thin in the wilderness; `/town city` takes you to the nearest. Villages and towns with a square, streets,
houses, fields, a forge and lamps, joined into a network of winding paths -- gravel, sandstone,
cobblestone or beaten earth by the land, with signposts, milestones, lanterns and bridges. They are
inhabited by three species: human farmers, frog fishers and mole gatherers, each with a home, a
job, meals and a bed. Every village has:

**Museum, album and paper** (`mods/villagers`, `mods/album`). Every village builds a museum: its curator
puts the first of each fish, ore, gem and find a player brings on show and pays for it in rubies. A
camera takes real photographs -- hold the right button to look through its viewfinder, left click to
shoot -- instants everybody sees as they were taken, kept in an album (`/album`) and hung in frames; a photograph of a peak, the
Hollows, a relic or the clouds is worth something to a museum. And a village's board keeps its paper:
who held it through a siege, brought a caravan in, gave the museum something, or was caught stealing.

- a watch (guards, archers, and an inspector who checks bags for stolen goods: theft is marked,
  and a thief is forgiven once, then hunted);
- a mayor who sells plots and houses, and a builder who builds them block by block with materials
  brought by the village's lumberjacks, miners and diggers;
- a merchant and workers who trade in rubies, with prices set by supply, and a treasury;
- a mine, a craftsman who remakes tools and mends what you hold for rubies (a tool
  or armour: what its material is worth times how worn it is), and homes for every role.

**Territories** (`mods/territory`): a boundary stone founds a territory that grows while its
owners stand in it. Inside, owners are faster and tougher, strangers weaker; what strangers take
there is marked stolen.

**Plaza games** (`mods/chess`, `mods/arena`): the chess table also plays Italian draughts and the mill;
a gong starts a three-minute PvP round in the ring round it, scored, with a standing kept.

**Decoration** (`mods/building`): stained glass and panes in sixteen colours, stone and brick walls,
glazed and chequered tiles, chairs and tables of every wood, carpets, lanterns.

**Railways** (`mods/building`, `mods/carts`): track, curves, slopes, powered rails and switches as
proper models; a mine cart you climb into and ride seated.

**Blueprints** (`mods/blueprints`): copy a build between two corners (up to 32x24x32) onto a blueprint,
carry it, lay it out as a see-through ghost and build it by hand -- or have the village's builder or
a robot build it. A robot puts up a tower of scaffolding for what its hand does not reach and takes
it down after; scaffolding (six from three planks and four sticks) is climbed like a ladder, by
anybody.

**Zones** (`mods/zones`): a piece of a level saved out of the world, to make levels of. Build a room,
put **doorway** blocks in its sides where another piece may join and **marker** blocks where a world
puts its own things (start, exit, creature, loot, key, trigger), and `/zone save WORLD NAME X1 Y1 Z1
X2 Y2 Z2 [start|room|end]` saves the box, up to 64x48x64, with every block's turn. A level is zones
joined doorway to doorway, turned and mirrored as they need, from a start to an end, the same for
the same seed; a doorway nothing joined is shut. A zone is its maker's, and only in levels asked
for in their name, until an admin approves it (`/zone approve`); `/zone try WORLD` lays a level
beside an admin. For mod makers: `docs/MODDING.md`, "Levels out of saved pieces".

**Errands**: each village posts up to three on a notice board by its well -- bring what it lacks,
procure a material, craft tools, hunt at night, carry a parcel to another village, explore a far place --
taken and paid (from its treasury) at the mayor and the merchant; after five, the merchant gives a discount.

**Village events**, rung on the hall's bell and posted on the board: caravans of a merchant and a mule
carrying real goods to another village (buy from them on the road, or escort them for pay), rare night
sieges warned of at dusk (three waves against the watch: no villager lost, rubies for the defenders),
caravans from villages you have not seen yet (their merchant shows you the way, on your map too),
and the harvest feast on the last day of summer -- stalls and lanterns in the square, food at half
price, music, fireworks in the evening (`mods/fireworks`).

**Herding** (`mods/animals`): dye a sheep for coloured wool, milk a cow with a bucket (cheese, cake), keep a stable
with a trough of wheat or seeds that holds the animals and breeds them, and order a robot to tend them.

**Fishing**: what bites depends on the water -- perch and carp in lakes, trout in rivers, cod and
eels in the sea, tuna on the ocean, a rare goldfish anywhere -- and the toad fishers buy them.

**Alchemy** (`mods/alchemy`). A still brews a flask of water and an ingredient into a potion: night
sight, swiftness, stoneskin, mending, haste, water breathing, vigour -- three minutes each, kept if you
leave or the server restarts. Under water
the air lasts fifteen seconds (`mods/breath`).

**Bees** (`mods/bees`). Wild nests among the meadows' flowers, and hives of planks and honeycomb:
they fill with honey the faster the more flowers are round them, sleep through the winter, and help
the crops round them grow. A flask takes a bottle of honey (food), a bare hand two honeycombs (a
potion, a hive); a torch under them, or a smoker, keeps the bees from stinging. By day the bees fly
round them. Kept bees: a net catches a wild nest's queen, and an apiary takes her, frames to fill
faster, a wool wrap for the winter and an infuser that makes special honey from what is round it
(glowcaps, lava, amethyst); a press works it into honey lamps, ember wax for the furnace, and
amethyst with now and then a diamond.

**Hollows** (`mods/deep`). Under the bedrock of some regions lies a sealed cavern country, reached
by a sinkhole with rungs down its side: glowing fungi and moss, crystals, lava lakes, and an altar
whose guardian wakes when you come near. Pale lurkers roam the caves.

**Relics** (`mods/relics`). Rare desert temples, wrecks and sunken ruins, each a small puzzle in
front of its chest: glyphs to set as the wall shows, a logbook's paces to count and dig, shards to
put back on their pedestals.

**Map and compass** (`mods/maps`). A compass held points home, to your bed or the spawn; a map
held shows the land round you where you have been, kept by the server across sessions.
A **minimap** (a map, a compass and a gold ingot) anywhere in the bag keeps a small map of the
land round you, as built, in the top right corner, with the portals and villages on it. A
**seeking minimap** (four lapis more) also marks the hidden portals within 128 nodes; a **deep
minimap** (a diamond and two rubies more) shows the diamond, ruby and gold under you.

**Waystones** (`mods/travel`). A waystone stands by every village's well, and one can be made
for a territory: touch one to remember it, then pay a ruby every 200 nodes to open a portal
from any waystone to one you remember, for anybody to walk through, for five minutes. A world
holds as many portals as are built; only the ones near players are live at once.

**Carts** (`mods/carts`). Five iron ingots make a cart: right click a rail to sit in it and ride,
jump to get out. Rails run both ways, turn corners and climb slopes; a powered rail drives a cart at 11 m/s when
cinnabar powers it and is a station when not; a powered switch turns a cart right.

**Boats** (`mods/boats`). Five planks make a boat: right click the water to sit in it, row at twice a
swim and steer with A and D (it shoves creatures aside and bounces off other boats), right click a shore (or run aground) to step out with it back in the bag.

**Gravity** (`mods/gravity`). Gravity panels (iron, glass and a crystal shard, eight at a time) glow on floors, walls
and ceilings: walk into one on a wall and you go on up it, and across the ceiling, as long as there are panels
under your feet. The gravity boots (iron boots, two panels and a crystal shard) need none: worn, a right click with
an empty hand on a wall or a ceiling, up to 32 blocks off, makes it your floor, and another click brings you back.
A panel's face that is up, for you, is gold.

**Falls** (`mods/falls`). A fall costs a point of health a block past the third; the cushioned boots (iron boots, two
feathers, two wool), worn, make every fall free. The worlds made of jumps put them on you as you come.

**Flying** (`mods/glider`, `mods/balloon`). A hang glider of wool and sticks, held in the hand, opens
when you step off a height and carries you where you look -- look down to dive, up to slow, crouch to
fold it and drop. A hot-air balloon goes up from open ground: jump to rise, crouch to come down, the
keys and the wind take it slowly along, up over the clouds; landed, right click to fold it away. The
glider's pilot hangs prone on its bar; the balloon's stands in the basket and pulls the burner's valve
as it rises, the flame roaring up into the envelope.

**After the ending** (`mods/rewards`). Whoever has beaten l'Ospite finds the worlds' tools in the
sandbox, in a smaller way: the rope gun (thirty hooks a day), a portal gun (twelve shots a day, on any
wall) and the kart, to drive anywhere (F gets out). `/rewards` gives them again.

**Weather** (`mods/weather`). Clear skies, then rain or a storm for a few minutes: the sky
and the clouds go grey, rain falls round you and stops at roofs, the fields under the open sky
are watered. In the tundra and on the peaks it snows and the snow settles; in the desert
nothing falls. A storm strikes the ground near players, with thunder. Seasons of five days each:
the leaves turn orange in autumn and dull in winter (spruce stays green), summer storms more,
spring rains more, the fields slow in autumn and in winter grow only under lamps, and in winter
it snows everywhere but the desert. Traders charge double for food in winter and for wood in
autumn.

**The sky** (`mods/sky`). One clear night in five brings a meteor shower, and now and then a meteorite
that comes down near you, digs a crater and leaves a stone with a diamond and raw iron in it. In
winter the aurora hangs over the north, seen from the tundra and the peaks. One day in twelve an
eclipse darkens the land for three minutes, and the night's creatures come out. `/sky` brings one on.

**Creatures.** Zombies and skeleton archers come out in the dark and burn in the sun; pigs, cows,
sheep and chickens graze, breed and grow; a dog and a cat can be tamed and follow you
(`mods/mobs`, `mods/animals`, `mods/pets`).

**Survival and crafting.** Bag and hotbar, crafting, chests (two side by side make a double one),
a furnace with input, fuel and output rows, tools in six materials that wear out (wood, stone, copper, iron, gold, diamond), armour in
five, hunger, experience and an enchanting table, beds that skip the night, farming (hoe, seeds,
wheat, bread, melons and pumpkins, water and light), fishing, sugar cane, paper and books, doors, ladders and
trapdoors.

**Oil** (`mods/oil`). Rare wells on the plains and in the desert: a black seep of crude and lumps
of tar on the ground, and under it, deep down from just over the bedrock, a reservoir of a few
thousand cells of crude (the pump prefers it to lava or water a cave brings in reach). A **pump** put
over it goes down with **drill pipes** (right click the pump holding them: one block deeper a
click) to the liquid and draws it, a bucket every 3 s, burning fuel (a coal, four buckets): crude,
lava or water (endless from a source with two sources beside it). What it draws goes into a
**tank** beside it, along copper **ducts** to a tank or a refinery (a
duct reaches out only to the ducts and machines beside it, so a run bends where it is laid), or
into empty buckets put in the pump. The **refinery** makes a bucket of crude, in 8 s, into two
**fuel canisters** and one **bitumen**, filling white **empty canisters** (four iron plates make
two; whatever burns a canister gives the empty one back), or pours the fuel into a tank beside it;
crops in it (64 wheat) make four green **biofuel** canisters. Bitumen with gravel makes
**asphalt**, walked on faster.
The jetpack burns the canisters (240 s of flight) and buckets of lava (90 s), taking them from the
bag by itself. A **tank** is glass in a steel frame, and shows how full it is: 16 buckets a block of
water, lava, crude, milk, fuel or biofuel, and tanks touching face to face are one tank of any shape (up to 512 blocks, one liquid: liquids
are not mixed), filled from the bottom a layer at a time, shared evenly across each layer, so a
wall, a tower or a sprawl of them stands full to one level like one vessel.

**Parts** (`mods/parts`). The machines are made of parts made first: iron and copper **plates**
(two ingots), **iron gears**, a **copper coil**, a **valve** and a **gauge**. The pump wants plates,
gears, a valve and a gauge; the refinery a gauge, gears and the coil; tanks, plates and a valve;
the jetpack plates and two valves (numbers in `docs/PROGRESSION.md`).

**The progression** (`docs/PROGRESSION.md`). Six metals in a row (wood, stone, copper, iron, gold,
diamond), obsidian that only diamond takes back, monsters stronger the further from the spawn,
the land's keys behind gates with four lamps lit or more, and each world's own gift on the first
level of difficulty 4 or more.

**Machines.** Cinnabar circuits (`mods/cinnabar`): dust, levers, buttons, torches, repeaters,
comparators, lamps, pistons, observers and hoppers, so clocks and logic work. Conveyor belts
(`mods/conveyor`) that merge, turn and climb, with sorters and extractors. Item pipes
(`mods/pipes`) with routed networks: interface pipes whose chips extract, receive, broadcast and
keep stock, request pipes that ask the network for things, firewalls; two working networks stand
east of the spawn. Helper robots
(`mods/helpers`) you program with up to six orders: chop trees, plant, dig, mine, sort chests,
cook, quarry, light up the land, follow you.

**Circuits** (`mods/circuits`). Alloy wire that carries power without fading, insulated wire in sixteen
colours that joins only its own colour, cables that carry sixteen signals at once, risers, sixteen logic
gates (AND, OR, NOT, XOR and friends, latches, pulse, timer, counter, random, light sensor) and lamps that
light in their colour. They work with cinnabar; dust goes into a wire through a repeater or a buffer gate.

**Cameras** (`mods/cameras`). A camera -- on a floor, a wall or a ceiling, wherever it is put -- and a
screen: right click the camera, then the screen, and the
screen shows live what the camera sees -- the base, the race, a village. Right click the screen again
to take the camera's controls: the view goes onto the screen and W A S D turn the camera. A camera that sees somebody
powers the cinnabar beside it: a door that opens, a lamp, an alarm.

**Passport** (`mods/passport`). Every friend server a portal brings you from stamps your passport
(`/passport`). A letterbox sends a parcel -- what is in your hand -- or a letter to `name@server` on a
friend server, given to them the next time they are in. A friend that is down gets it when it is back
(tried every minute for three days of this server running, then a parcel comes back to you).

**Games on the plaza.** Chess (`mods/chess`) with every classic rule, a clock and nine variants
(960, king of the hill, three-check, racing kings, losers, atomic, crazyhouse, horde). Cards
(`mods/cards`) with the forty-card Neapolitan deck: briscola, cinquiglio, scopa and tresette, for
two to five players, with the table playing the empty seats. Scala quaranta (`mods/scala`) on its
own two-by-two table, with two French decks and four jokers: melds worth 40 to open, out at 101,
for two to four players, bots in the empty seats; a set of all four suits goes to the discards at
the end of the turn. A French card table (`mods/french`, blue felt)
with eight games and bots in the empty seats: burraco, canasta, machiavelli (take the melds on the
table apart and put them together again), Texas hold'em with side pots, blackjack against the
table, hearts, and two patiences for one: klondike and spider (one, two or four suits). Each game's menu has its rules. At the card tables cards are
dragged (the hand reordered too), the wheel zooms in on the felt under the cursor and the middle
button held leans over it. In klondike a card let go near a place it may go goes there, one let go
in the wrong place shakes and goes back, a double click sends a card up, and once every card is
face up the rest go up by themselves. Each player's Options in the table's menu turn on and off
the card rising under the cursor (and by how much), its name, the flights' speed and dragging.

**Characters and gear.** Choose robot, man, woman, mole man or frog man (or an add-on's, like the lizard man in
[`lizard`](https://github.com/giacomo986/CubesAndPortals-addons/tree/main/lizard)), a style, three colours and
two accessories, all seen by everyone. On your back: a jetpack to fly (it burns fuel: buckets of lava or canisters of refined
fuel, see **Oil**), a leather backpack with
27 slots of its own, or a metal backpack with two jointed arms that each hold a tool. The
creative catalogue (C) has a search box and tabs by kind (all, blocks, tools, weapons,
wearables, other items). `/creative on` is creative mode: flying without the
jetpack, no damage, fast digging (free in a world of your own, admin on a server). `/time` sets
the hour, `/kill` takes you back to your bed or the spawn when you are stuck. In a world with a
trial, `/giveup` gives it up: you die and come back on the sandbox, outside the world's gate. What a pedestal or an
altar holds (a key, the portal gun, a shard) hangs over it, turning.

### The engine

- **Voxels.** 32³ chunks, greedy meshing on threads, 12-byte vertices, flood-fill light from the
  sun and from blocks, ambient occlusion, frustum and occlusion culling, an on-screen profiler
  (F6).
- **Light.** Real darkness: a cave without torches is black, and night is nearly so. Sun and moon
  cast shadows (leaves too); torches light the faces turned towards them. The old light is still
  there: Options, Light: classic. Lamps light in their own colour: a block gives light of the colour it is registered with, paler, and two lights meet in a mix.
- **Portals.** A seamless image of the real view, recursion up to three levels, all 24
  orientations (floor, wall, ceiling, turned), bodies cut as they cross, and the horizon levelled
  after a tilted crossing. You keep your speed through a portal, turned with it. Portals are
  **built in game** (`mods/portal`): a frame around a hole opens when its last block goes in, up
  to 16 per world. An opening without its other end is closed by an animated membrane. From the
  frame's menu (right click) its builder, or an admin, picks where it leads, its colour, whether it
  scales and whether it is a window: it shows its other end and lets nothing through.
- **Worlds and servers.** Two worlds in one process, portals to **another server** with signed
  tickets, and several worlds (rooms) on one server and port. An admin links a frame built in one
  room to a frame in another from its menu; such portals take one of a room's mouths only while a
  player is near, so a world holds more of them than it has mouths. The world has no edge: columns are
  generated or loaded as players get near, and dropped when nobody is.
- **Network.** A headless server at 20 ticks a second, ENet + zstd, X25519 + XChaCha20-Poly1305
  encryption, key-based player identity, content-addressed media with a disk cache shared between
  worlds. The client **adopts** the server's block table; the server validates movement and casts
  the rays of every shot.
- **Modding.** Luau, one VM per mod with a memory quota, an interrupt budget and capabilities. Hot
  reload (F5), a typed event bus, a scriptable ECS, ABM/LBM, mapgen stages, blocks as boxes or
  models, per-world and per-body movement, `.cnpmod` packages with versions and dependencies. A
  world can send **Luau code to the client**, in a sandbox without files or network, and the
  player can refuse it. Guide in [`docs/MODDING.md`](docs/MODDING.md).
- **Saving.** SQLite: chunks, chests, bags, players' positions and the mods' storage. Only what
  changed is written, in one transaction, and the server saves when stopped with Ctrl+C. Blocks
  are stored by name, so adding a mod never forces a new world.

The full plan and its decisions are in [`docs/DESIGN.md`](docs/DESIGN.md).

## Playing and testing: reference

After building ([above](#building-from-source)), from the checkout:

```sh
ctest --test-dir build                       # 22 tests, about two minutes; -LE gpu skips the one that opens a window

./build/src/client/cnp_client                # the title menu
./build/src/client/cnp_client --quick        # quick start: a local test world, nothing saved

./build/src/server/cnp_server --listen 25301 --ticks 0 --world 128 --world-file world.db
./build/src/client/cnp_client --connect 127.0.0.1 --port 25301 --name player

# The arena shooter: a sandbox and the arena on one server
tools/fps.sh --fresh

# The arena alone: the client has no mods, the server sends them
./build/src/server/cnp_server --listen 25302 --mods games/yafps/mods --textures games/yafps/textures
./build/src/client/cnp_client --connect 127.0.0.1 --port 25302 --name player

# The action RPG: a sandbox and the arpg world on one server, behind a stone arch
tools/arpg.sh --fresh

# The timed track: with --portals you spawn on the road, in front of the start
./build/src/server/cnp_server --listen 25303 --portals --mods games/track/mods --textures games/track/textures
./build/src/client/cnp_client --connect 127.0.0.1 --port 25303 --name player

# A sandbox with two portals, to the arena and to the track, on three servers.
# Each leads back to the opening it was entered from (/0, /1). Without --ticks 0 a server stops after 50 s
./build/src/server/cnp_server --listen 25301 --ticks 0 --portals --portal-to 127.0.0.1:25302/0 --portal-to 127.0.0.1:25303/0
./build/src/server/cnp_server --listen 25302 --ticks 0 --portals --portal-to 127.0.0.1:25301/0 --mods games/yafps/mods --textures games/yafps/textures
./build/src/server/cnp_server --listen 25303 --ticks 0 --portals --portal-to 127.0.0.1:25301/1 --mods games/track/mods --textures games/track/textures
./build/src/client/cnp_client --connect 127.0.0.1 --port 25301 --name player

# The same on one server, as rooms: sandbox, track and inferno (tools/track.sh does this, with every world)
./build/src/server/cnp_server --listen 25301 --ticks 0 --portals \
    --room sandbox --portal-to @pista/0 --portal-to @inferno/0 \
    --room pista --mods games/track/mods --textures games/track/textures --portal-to @sandbox/0 --portal-to @inferno/2 --portal-to @inferno/1 \
    --room inferno --mods games/inferno/mods --textures games/inferno/textures --fallback-textures assets/textures --portal-to @sandbox/1 --portal-to @pista/2 --portal-to @pista/1
./build/src/client/cnp_client --connect 127.0.0.1 --port 25301 --name player   # --room inferno to go straight there
```

### Controls

| | |
|---|---|
| WASD, Space, F | move, jump, fly (with a jetpack) |
| Left / right click | break / place (with an empty hand, use the block) |
| Wheel or 1-9, E, C, Q, H | hotbar slot, bag, creative catalogue, drop, swap hands (the left hand holds what the right does not) |
| T, / | chat, chat with a command (`/help`, `/list`) |
| V, F11, ESC, F1 | third person, full screen, pause menu, hide hands and hotbar |
| F3, F4, F8 | info, territory borders, cells where monsters can spawn |
| F5, F6, F7, F2 | reload mods, profiler, next texture pack, occlusion culling off |
| F9 | the outline round the block aimed at, on and off (also Options > Video) |

Every key in the table but ESC can be moved in **Options > Controls**: click a key, press the new
one (ESC leaves it, Backspace leaves the action without one); the middle and side mouse buttons do
too. A mod's own keys (`core.register_key`) are listed there as well. A torch goes on a floor, a
wall or a ceiling, and a torch (or any block that gives light) held in either hand lights round
the player as it would put down -- round corners, not through walls -- for everybody to see.

Options are kept between runs. `CNP_HITCH_MS=30 cnp_client ...` prints every frame longer than
30 ms with the profiler's sections.

### The title menu

**Play** starts a world of your own on a local server, with the key in
`~/.local/share/cubes-and-portals/player.key`; the list shows the saved worlds, the green button
on top creates a new one (name and seed), and Edit renames or deletes one. A world made by an
earlier version has an amber frame and that version beside its name (its `version` file, written
once when it is made; "old version" for one from before the file). **Multiplayer** keeps
a list of servers, each with a coloured dot (grey untried, amber trying, green with its ping, red
if it did not answer). The account belongs to the server: you pick a server, then give a name and
password for it, from which your identity is derived (Argon2id) instead of being kept in a file;
the server's key is pinned at the first join. **Host a server** opens your worlds to others on a
port of your choice, and the pause menu shows the address to give them. **Character** picks
species, style, colours and accessories. **Options** has the mouse, the volume, the language (English, Italiano, Português) and the update check, and its **Controls** page moves the keys; its **Video** page has window, borderless or full screen, the game's resolution (independent of the window's size, in every display mode; the image is scaled to fill it), VSync, FPS limit, view distance, field of view, light, shadows, portal detail, a plain storm sky (no whirls, for weak PCs), brightness for the dark and gamma (more lifts the shadows and leaves the lit as it was; 1.5 on a phone).

**Test this PC** (Options > Video) finds the settings the machine keeps a steady 60 FPS at, in about 10 to 20 seconds: it draws a small world of its own at up to five tiers, shows the best one that fits and asks whether to use it. It starts by itself on the first run and can be run again whenever you like, from the title screen or during a game (which goes on meanwhile: stand somewhere safe). ESC stops it and leaves everything as it was. How it chooses: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md#how-the-video-settings-are-chosen).

**Translations** are `assets/lang/<code>.txt`, one line `text as written = translation` with `{}`
for the parts that vary. They apply to everything the client draws: menus, mods' panels and
notices, chat and HUD text, and item names. A missing line leaves the text as it is.
`python3 tools/lang_check.py` lists what the mods and worlds show that `it.txt` (for English text)
or `en.txt` (for Italian text) has no line for, and what any other language (`pt.txt`) lacks of
either of them; run it after changing a mod's text.

### Client (`cnp_client`)

| Flag | What it does |
|---|---|
| (none) | The title menu (above) |
| `--quick` | Quick start, no menu: a single-process local world that is not saved |
| `--connect HOST` `--port N` `--name NAME` | Join a server instead of making a local world |
| `--livery N` | What the player looks like, for a join with `--connect` |
| `--addon-species NAME` | An add-on's species to be, by its name, for a join with `--connect` (each server numbers it its own way) |
| `--server-key HEX` | Accept only the server with this key (the server prints it at startup) |
| `--player-key FILE` | Where the player's identity is (default `player.key`, created on first run) |
| `--watch HOST:PORT` | Look into another world as an observer (repeatable) |
| `--world-code refuse` | Do not run the code that worlds send to the client |
| `--no-update-check` | Do not ask GitHub for a newer release (like Options, Updates: off, but for this run only) |
| `--media-cache DIR` `--no-media-cache` `--media-cache-size MB` | Cache of downloaded media |
| `--textures DIR` (repeatable) `--no-textures` | Texture packs; with more than one, F7 cycles them |
| `--models DIR` `--no-models` `--model FILE.gltf` | Where to look for models; a character in front of the spawn |
| `--mods DIR` `--seed N` `--world N` | Local world: mods, seed, side in blocks |
| `--user-mods DIR` | Local world: more mods, loaded with `--mods` as one set |
| `--play-world NAME` | Straight into that saved world, past the title screen (what the launcher starts) |
| `--join-listed HOST:PORT` | That row of the server list, joined as if clicked (the launcher, following a server) |
| `--day-length S` `--time T` | Day length in seconds, starting time (0..1) |
| `--dual` `--facing` `--oriented` | Test scenes: two worlds, two facing portals, a portal lying down |
| `--recursion N` `--portal-scale F` `--portal-config FILE` | Recursion depth (0-3), render target resolution, portal shape ([`config/portal.cfg`](config/portal.cfg)) |
| `--ui-size N` | Interface size for this run: 0 auto, 1 small, 2 normal, 3 large (Options > Video keeps the player's own) |
| `--log-view` | Trace the view around every crossing |
| `--bench` `--dual-bench` `--soak S` | Measurements: FPS and scripting cost, cost of the second world, automatic flight |
| `--verify` | The portal continuity test (run by `ctest`) |
| `--played` | A timed run that looks and sounds as one played: the options' window, display mode and sound, not a fixed silent window -- a scripted run to film (`tools/film.sh`) |
| `--play-seconds S` `--watchdog S` | Exit after S seconds; dump the stack if a frame does not arrive within S seconds |
| `--shot S` | A screenshot in `bench/play.png` after S seconds of a timed run |
| `--fly-down N` `--walked-down` | In a timed run: fly up N blocks and come back down, reporting what landing costs |

The full list is in `main()` in [`src/client/main.cpp`](src/client/main.cpp).

### Server (`cnp_server`)

| Flag | What it does |
|---|---|
| `--listen PORT` | Accept players. Without it, generate the world, run `--ticks` ticks and print its hash |
| `--bind HOST` | The address to listen on (default all of them); the client's menu uses 127.0.0.1 |
| `--world N` `--seed N` `--world-file FILE` | Side of the region generated at startup (default 128; the world has no edge), seed (default 1), SQLite file to save to. One server per file: a second one finds the lock and exits |
| `--world-depth N` `--world-top N` | Only when a world is made: how far the diggable rock goes under y 0 (default 0, the old bedrock on y 0; up to 1024, in steps of 32, over a floor of bedrock) and how high the world is (default 64), which is also what the mountains rise into. Kept beside the world file as `<file>.shape`; a world made before keeps 0 and 64. The title screen's new world defaults to 128 and 256 |
| `--save-every S` | How often to write what changed (default 10 s; 0 only on shutdown). Ctrl+C or SIGTERM save and stop |
| `--mods DIR` `--no-mods` | The world's mods |
| `--user-mods DIR` (repeatable) `--no-mod NAME` (repeatable) | More mods, the player's own, loaded with `--mods` as one set: one `depends` order, and a name already loaded refused. A world started from the title screen passes `~/.cubes-and-portals/mods` (Windows: `%APPDATA%/cubes-and-portals/mods`) to its sandbox room and its pocket halls, then the world's own `mods/`, and `--no-mod` for each name its `mods.conf` turns off (`off = a, b`). A mod among them with `rooms = all` the server loads in every room |
| `--add-mod DIR` (repeatable) | One mod's own directory, loaded with the others; the server writes it itself for a `rooms = all` mod |
| `--textures DIR` `--no-textures` | The media the world serves |
| `--day-length S` `--time T` | Day/night cycle |
| `--key-file FILE` `--no-encryption` | The server's identity; encryption off (testing only) |
| `--max-players N` `--require-identity` `--no-observers` | Seats, players required to have a key, no observers from other worlds. A name belongs to whoever used it first, kept in the world file |
| `--names` `--free-name NAME` | With `--world-file` and no server running on it: who owns each name, or free one. Whoever joins next with that name inherits the old owner's bag and position |
| `--owner NAME` | Whoever plays under NAME with an identity owns the server. The client passes it for the worlds it starts |
| `--config FILE` | The flags from a file, one `key value` (or `key = value`) a line, `[room NAME]` for a room, `#` comments; `key = true` is the bare flag. Read where it stands, so flags after it win |
| `--rcon PORT` `--rcon-password PW` | Admin commands over TCP on 127.0.0.1 only: `tools/admin.sh -p PORT ban bob 2h`. Put the password in the config file, not on the command line |
| `--motd TEXT` | The message of the day, said in chat to each player coming in (also `/motd`) |
| `--restart-at HH:MM` | A restart every day, with ten minutes of warnings; under `tools/serve.sh`, which starts it again |
| `--backup-every 6h` `--backup-keep N` | Copies of every world file beside it (`NAME.backup-DATE`), made while the server runs; the newest N stay (5). `/backup` makes one now |
| `--max-per-address N` | At most N players from one address |
| `--watchdog S` | A room that has not finished a tick in S seconds aborts the server with its stack printed, for `tools/serve.sh` to start it again |
| `--federation PORT` | Friend servers (`/friend`): sealed, signed lines on this TCP port, under the ticket key (`--ticket-key`, or WORLD.sign) |
| `--rules-file FILE` `--no-update-check` | Rules each player accepts before playing; no asking GitHub for a newer release ([`docs/ADMIN.md`](docs/ADMIN.md)) |
| `--webhook URL` | Admin actions, start, stop and reports POSTed there as JSON ([`docs/ADMIN.md`](docs/ADMIN.md#webhooks)) |
| `--report FILE` `--since 7d` `--json` | No server: what a world file remembers -- players, play time, most at once, joins by hour, rooms, who was turned away, staff actions, restarts and crashes, crossings in from other servers |
| `--portals` `--portal-to HOST:PORT[/N]` | A pair of server-managed openings; `--portal-to` says where the first leads (and which opening `N` you come out of); repeated, the second, third and fourth |
| `--ticket-key FILE` `--portal-peer-key HEX` `--trust HEX` `--require-ticket` | Signed tickets for crossing between servers |
| `--mobs N` `--ticks N` `--quiet` | Test mobs, ticks before exiting, less logging |
| `--rooms-file FILE` | Rooms started and stopped while the server runs: a `[room NAME]` line and that room's flags; one starts when a portal or a player leads to it and saves and stops when left alone. A name that ends in a star (`[room home-*]`) is a template, a room made from it for each name asked for: every player's own room. `/room` manages them ([ADMIN](docs/ADMIN.md)) |
| `--room NAME` | A room: one more world on the same server and port. What follows applies to that room only (`--mods`, `--world-file`, `--portal-to`...), what comes before the first `--room` to all of them. `--portal-to @NAME[/N]` leads to another room; bag and health are shared between rooms. The client picks a room with `--room NAME` |

### Server administration

Typed in chat by a player whose role allows it, on the server's stdin without the slash, over
RCON (`tools/admin.sh`), or with the buttons of the `/admin` page. Roles (guest, player,
helper, moderator, admin, owner, also per room), bans, mutes, the whitelist, warnings,
reports and notes, rules to accept, alt accounts, restarts with warnings and maintenance, the message of the day, visits and
`--report`, `/inspect` and `/rollback` of what a player changed, backups, webhooks, `/bag` and
`/give`, and friend servers that share bans, presence, a chat, one bag for each player and portals
built between them (a gold frame an admin sets up from its menu).

**Every command, permission, flag and `server.conf` key is in [`docs/ADMIN.md`](docs/ADMIN.md);
every chat command, the players' too, with what it does, in [`docs/COMMANDS.md`](docs/COMMANDS.md).**
`/help` in the game lists the ones you may use.

`tools/serve.sh -l logs build-release/src/server/cnp_server --config server.conf` keeps a
server running across restarts and crashes, with a log a day.

### Tools

| | |
|---|---|
| `tools/play.sh` (`local`, `--fresh`) | Builds in Release, starts server and client with every mod and a world saved in `worlds/play/` |
| `tools/track.sh` (`--fresh`) | A server with the sandbox and every world as rooms, as the title menu starts it but with every world unlocked (a copy of `mods/keys` with `ALL_OPEN`; worlds and logs in `worlds/track/`); `--fresh` also makes you its owner, so the creative catalogue (C) is open; `--lap NAME[:LAPS]` (`loop`, `ring`, `grand`, `inferno`, `loops`, `portal`) gets into a kart in the paddock and drives laps of that track by itself, along the track's `line` in `track_game`: to the start line, Space, "lap on your own" on its menu; `:bots` after the laps races the bots |
| `tools/film.sh` (`--fresh`) | A world to shoot video in: `tools/track.sh`'s, in `worlds/film/`, with the clock and the weather standing still, no hunger, the bag kept on a death, and `/mark NAME` and `/shot NAME` to keep a camera's place and look and go back to it from any room (`tools/film_mods/film`). The outline of a video of the game, with the commands to each shot: [`docs/VIDEO.md`](docs/VIDEO.md) |
| `tools/video/rec.sh` | Records the game by hand: one key starts it, the same key stops it. The screen the game is on at 60 fps and only the game's sound, into `~/Video/CubesAndPortals-video/manual/`. `tools/video/join.py` joins whole clips with transitions; `voice.py` and `edit.py` make the voice-over and a cut with titles: [`docs/VIDEO.md`](docs/VIDEO.md) |
| `tools/arpg.sh`, `tools/fps.sh`, `tools/chambers.sh`, `tools/platformer.sh`, `tools/shmup.sh` (`--fresh`) | The sandbox and one world, for working on that world |
| `tools/portallab.sh` | A scene for checking portals by eye (games/portallab): glass seen through openings, a ceiling one to jump into, two floors to bounce between, openings that slide, chase and turn on every axis; `/lab wall`, `glass`, `head`, `bounce`, `view`, `slide`, `chase`, `spin`, `spiny`, `spinz`, `still`, `at <degrees>`; a door-sized opening onto one an eighth high that shrinks you to 1/16, `/lab tiny`, `g1`, `scale <s>`; demo rooms after Portal Explorer (optozorax), `/lab room` (a room that leads into itself), `loop3`, `loop3x` and `loop5` (three or five rooms round a corner), `booth` (bigger inside); `-- --recursion 4` to see deeper |
| `tools/windowlab.sh` | Bodies seen through a window onto another world (games/windowlab): two rooms, six creatures marching past the far mouth. |
| `tools/vehiclelab.sh` | Vehicles through portals (games/vehiclelab, over the sandbox's mods): a cart line into one opening and out of another a quarter turn round, a boat channel the same; a portal carried by a train round a bend; `NAME=boat` or `train` starts there, `/vlab rail`, `boat`, `train`, `watch`; a timed client wants `--keep-portals` |
| `build/tools/cnp_modpack pack mods/ore` | A mod in a `.cnpmod` file, which loads from `mods/` like a directory |
| `tools/dist/package-*.sh` | The packages for Linux, Windows and macOS ([`docs/BUILDING.md`](docs/BUILDING.md)) |
| `build/tools/cnp_netshape` | A UDP relay with delay and loss, to try slow links |
| `build/tools/libcnp_clock_skew.so` | An `LD_PRELOAD` that shifts a process's clock, for the tickets |
| `tools/two_machines.sh` | Two servers in containers, with real MTU and NAT |
| `tools/admin.sh` (`-p PORT`) | One admin command to a running server over RCON; the password in `CNP_RCON_PASSWORD` |
| `tools/serve.sh` (`-l DIR` `-k DAYS` `-w URL`) | Keeps a server running across restarts and crashes, a log a day; crashes POSTed to the URL |
| `build/tools/cnp_bake_textures` | Regenerates the blocks' placeholder textures |

### Tests

Twenty-two, chosen because they guard things that break silently and cost dearly: input from the
network (`protocol`, `chunk_codec`, `crypto`), the server's table of players once they are in
(`session`), the files a world sends (`media_cache`), saved worlds (`storage`, `migration`,
`persistence`), portal maths and collisions (`portal_math`, `portal_traverse`, `physics_box`,
`portal_continuity` on the GPU, on a 1920x1080 Xephyr of its own when Xephyr is there), a body that falls another way (`down`), hands kept out of the body (`arm_way`), lamplight (`light`), the mods' sandbox (`script_isolation`), the mods
themselves (`mods_smoke` starts every game and fails on a mod that did not load or was switched
off; `mods_play` does the same with a player walking, chatting and digging in each world;
`mod_notice` checks that a mod switched off is told to its admins, and only to them; `api_types` ties the hand-written part of `core` to its types), and client and server
agreeing on the world (`worldgen`, `two_process_join`). The rest is checked by playing. Why each
one exists is in [`tests/CMakeLists.txt`](tests/CMakeLists.txt).

## Technology

| | |
|---|---|
| Graphics | raylib 6.2 behind a thin `gfx_*` interface, OpenGL 3.3 core |
| Languages | C++20 for the engine, Luau 0.748 for scripting |
| Network | ENet 1.3.18, zstd 1.5.7, Monocypher 4.0.3 |
| Physics | Jolt (vehicles) and the engine's own (bodies, blocks, portals) |
| Storage | SQLite 3.54.1 |
| ECS | Flecs 4.2.0 |

## Documentation

Every document is in English (`.md`), Italian (`.it.md`) and Brazilian Portuguese (`.pt.md`); the
links below go to the English one.

- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md): how the code is laid out today and where a new
  feature goes.
- [`docs/DESIGN.md`](docs/DESIGN.md): feasibility study, decisions, milestone plan, risks.
- [`docs/MODDING.md`](docs/MODDING.md): writing a mod; [`docs/API.md`](docs/API.md): the Luau
  API, generated from `src/script/api.luau` (English only).
- [`docs/TEXTURE_PACKS.md`](docs/TEXTURE_PACKS.md): making a texture pack.
- [`docs/STORY.md`](docs/STORY.md): the story, its characters and what of it is in the game.
- [`docs/PROGRESSION.md`](docs/PROGRESSION.md): progression and balance: metals, monsters,
  economy, portals, fuel, with every number.
- [`docs/PIPES.md`](docs/PIPES.md): pipes, chips and item networks, for players and mod writers.
- [`docs/BUILDING.md`](docs/BUILDING.md): building, packages, versions and the Flatpak repository.
- [`docs/ADMIN.md`](docs/ADMIN.md): running a server: every admin command, permission, flag and
  `server.conf` key.
- [`docs/COMMANDS.md`](docs/COMMANDS.md): every chat command, the players' too, with what it does.
- [`CHANGELOG.md`](CHANGELOG.md): what changed in each release.
- The worlds' guides: [the assault](games/assault/README.md),
  [the backrooms](games/backrooms/README.md), [the front](games/front/README.md),
  [the Inferno](games/inferno/README.md), [the parkour course](games/parkour/README.md),
  [the platform game](games/platformer/README.md), [the arcade shooter](games/shmup/README.md),
  [the tower defense](games/defense/README.md), [the cloud world](games/skies/README.md).
- [CubesAndPortals-addons](https://github.com/giacomo986/CubesAndPortals-addons/blob/main/README.md): add-ons kept outside the game, like the lizard man, and [the guide](https://github.com/giacomo986/CubesAndPortals-addons/blob/main/GUIDE.md) to make one.
- [`TODO.md`](TODO.md) (English): what is missing and what is broken.
- [`docs/archive/`](docs/archive/README.md): the history, milestone by milestone, with the
  measurements (in Italian, as it was written).

## License

The code is under the MIT licence ([`LICENSE`](LICENSE)). The libraries in `third_party/` each
have their own licence, in their folder.
