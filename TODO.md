# Open items

What is missing or wrong today, one short entry each. An entry leaves this file
when it is fixed or no longer matters. How each feature was built, measured and
fixed is in the archive, under the same OPEN-n / CLOSED-n ids that comments in
`src/` still cite:

- [`docs/archive/TODO-storia.md`](docs/archive/TODO-storia.md): up to 2026-09-13.
- [`docs/archive/TODO-diario-2026-10-09.md`](docs/archive/TODO-diario-2026-10-09.md):
  2026-09-13 to 2026-10-09.
- [`docs/archive/TODO-diario-2026-11-09.md`](docs/archive/TODO-diario-2026-11-09.md):
  2026-10-09 to 2026-11-09 (the ending, survival, the sandbox list, front,
  assault, admin, launcher, circuits), with every number.

Rewritten 2026-11-09 after a review of the whole game. The review's finding:
the game is wide (13 worlds, 84 mods) and most of the last month was checked
headless or by script. What it lacks most is not features but hands and ears on
what is built, and three or four structural fixes that each close many entries.

---

## Suggested order

1. Packages: 0.25.0-alpha.1 is the last tagged (2026-12-26; protocol 139; Android APK attached to the
   release by hand, CI builds only the desktop). The next one gets a new version, changelog entry and
   tag first.
2. The test rig (section below): done 2026-11-20 for the five left-click cases.
   The sounds: heard by Giacomo, 2026-12-07.
3. Models at join (first defect below): done 2026-11-20, looked at by eye.
4. One shared library for the front and the assault (Structure). Done 2026-11-19.
5. Giacomo plays through "To play by hand"; what he finds comes back here. (He has
   heard the sounds, 2026-12-07.)
6. Then the additions, in the order he picks.

## Waiting for a decision (Giacomo)

- Distribution: real Windows, Windows signing, OPEN-39: waiting for a
  certificate or a machine (2026-12-07). Android (OPEN-52) is released since
  0.22.0-alpha.1; a release signing key and more phones are still to come. macOS stays unsigned for good: no
  Apple developer account will be made (Giacomo, 2026-12-07).
- The Shoal's fight after its second revision: is it too hard, or too easy?
- Lab: 1000 points, 36 a shotgun shot, orbs of 3 are guesses.
- Progression (docs/PROGRESSION.md, 2026-12-09): the deep hollows' crystals stay dig
  level 1 (shards are wanted early) -- level 3 is one number, mods/deep/init.luau:29;
  sky crystals do not regrow but the islands are endless (5 crystals a diamond);
  a tool sold to a worker fetches the same worn or new; coal as jetpack fuel (left
  out on purpose); enchantments past III need the engine (two bits a kind).

## Story

The plot, the characters and what is built: [`docs/STORY.md`](docs/STORY.md)
(agreed with Giacomo 2026-12-11/12). Open here:

- Not seen in a client: a first-entry line in a themed world, a memory page on
  taking a key (the wake-up page was seen in Xephyr).
- The long pages are Italian only (laid out on the server, which does not know
  the player's language): the client should send its language at join, and
  mods get core.tr(player, text).
- core.mob_undying / core.mob_blows checked headless only (five blows of 1000:
  1 point left, 5 counted, dead at the next once mortal).
- Waiting for Giacomo: the entity, Vela's sentinel, the graveyard and the
  wasteland in detail, where Pepe and Bruno are first met.

## Creatures in cubes (2026-12-14)

Every villager, enemy and person that had no cube body has one, built by hand in
code (`tools/creature_cubes.py`, `tools/creatures_*.py`; the standard is in
docs/MODDING.md, "Creatures in cubes"). Checked: 45 bodies rendered from five
sides, walking seen in a client (not the manta, nor the giant), `death` seen for 24, every world loads
(tests/mods_smoke.sh), no file over 1 MiB. The clown's death went 0.88 m under the
floor since it was made: it now lies on it. Open:

- Not seen in a client: attack, shoot and hurt clips on the new bodies (attack seen
  for the butcher and the yafps guardian, whose rising launcher is seen in renders only); the manta
  in flight.
- Basoalth (not the giant) has no `death` clip, as before: it only stands and absorbs.
- Frame rate with many of them on a phone not measured (4000 to 10000 faces each).
- The giant Basoalth chases in a rage, with elbows, knees and a cape of their own bones (`chase`
  in tools/make_assault_models.py; his steps and roar kept to it by `A.BEAT` and `A.CHASE`). Seen
  in the tunnel, riding in a jeep too. Rounds aimed from the jeep at his head as it is drawn: 55
  of the 58 with no wall between hit it (the 3 as he is thrown back in the roar, 90 off), and he
  reels. Not heard; his death and the blast seen in renders only.

## L'orco che balla e Borgo Campana (2026-12-21)

The sandbox's boss and his village (docs/SPOSI_E_ORCO.it.md, sections 3 and 4).
- mods/ogre: his body, 13 clips, the statuette, his sounds (tools/make_ogre_sounds.py), and the fight on the beat:
  three phases, the bow, the bell, the contrattempo, the HUD bar and beat track, the surrender and the choice.
- mods/villages: Borgo Campana in ruins, one a world.
- mods/borgo: its mayor rebuilds it site by site, with taxes and ordinances.
- Seen in a client against a server (tools/borgo_shot.sh). Typecheck, tests/mods_smoke.sh and ctest pass. The
  engine has 64 channels now (protocol 139): the ogre was the 27th mod with one. Open:

- Done later the same day: the test client's sounds (a world's sound looked for before its media arrived is looked
  for again a second later; the ogre's drums found in a recording, tools/borgo_shot.sh AUDIO=); mods/music fades
  the land's tune near a mod's own music (music:quiet, which the ogre says while he dances: 0.3 down to 0.03 at
  40 nodes, seen in the server); his scalp under the bell and the red stand of his statuette (make_statuettes.py
  `enemy`, and CLIP@S for a bust in a pose); the bow's bell slides less (it showed his head); the board's problems
  (seven, at dawn, three dawns to see to them), trust, families leaving and coming back, the curfew, the watch.
  Seen in the server: a problem handed over, prowlers called by night and struck down, a siege, a family leaving.
- 22 December: the ogre knocks over the trees he touches (tools/make_tree_cubes.py draws them falling) and his feet
  stay on the ground as he goes (tools/ogre_clips.py, which checks it when run). Seen in a client drawn in software at
  6 frames a second: there the standing blocks of a big tree took some 3 s to be redrawn after it had begun to fall
  (their data had come within a frame). To be looked at on a real screen.
- 22 December: a sword reaches the ogre. A mod's thing was aimed at in a person's box at its feet, whatever its model,
  and the server measured to that box's middle: now the client aims at the model's box and the server measures to the
  nearest of core.ecs.box. Seen: 23 blows of 23 landed, from 3 to 9.6 nodes off his middle. Then
  too far: mods/ogre counts a blow by hand only within 5.5 nodes of his middle.
- 22 December: every attack of his is shown on the ground before it falls, and hurts enough to want iron armour (the
  table in docs/SPOSI_E_ORCO.it.md). core.render.box draws its `a` under 255 seen through, as the mods that pass one
  meant (weather, arpg, assault, lab, shmup and others): seen only in the ogre's areas, the others are to be looked at.
- 23 December: the dance-off with him (mods/ogre/ballo.luau), on a screen split by the new core.hud.camera. Seen with a
  bot at the keys: one won, one lost. To be played by hand: how hard he is (SKILL), the windows (PERFECT, GOOD), and
  whether the sound comes late on some machine: the keys wait 0.08 s for it (SOUND, measured from a recording of
  the game), and 1 and 2 move them for a player whose sound is later (kept by the world, so set again in another one;
  a phone has no such keys). Ten keys in a row are worth 200 more, his too (ROW, BONUS). Three songs of its own since the 23rd (tools/make_ballo_songs.py), the
  keys on the notes of their tunes: seen and measured, not heard by ear. A phone can press the rows, but has no
  button for the challenge (G). mods/robot/robot.bin had come within 4 KB of the 1 MiB a server serves:
  tools/gltf_add_clips.py --slim took it to 830 KB, the clips the same.
- Not seen: the rings drawn, the bell struck by an arrow, the contrattempo, the feast at dusk, the wall problem's
  blocks counted, the board's new section on screen. Not heard by ear: any of his sounds. The balance (600 health,
  the damage numbers, trust's steps) is a guess: to be played by hand.
- Decided (21 December): the newlyweds are "alive" by a pact with Death; their worlds' sentinels are
  the Celebrant (graveyard) and the Road Eater (wasteland); after them the newlyweds help against the
  entity and are together again only when it is beaten, fighting from opposite sides to reach each
  other; whether they then stay alive or go together is up to the player, two alternative endings.
- Decided (22 December): the pact is to put the lost souls in order, recovered in the graveyard and destroyed in the
  wasteland (corrupted for good); ten side missions, five a world; the count of souls alone picks the ending (40 of
  60 and they live). Written in docs/STORY*.md and the doc ("Le missioni delle anime"); nothing of it built.

## Test rig (closes many entries below)

- Left click: done 2026-11-19. `--click-at x,y,z[,s]` walks up to a block,
  looks at it and holds the left button (let go when the block is gone);
  `--left-at t[,s]` holds it wherever the player looks. Both go down the
  platform layer (`plat_script_mouse`), so mods hear `mouse_left`, the dig and
  the swing run. Seen under Xephyr: a sandbox block dug, yafps' server told
  `fire1` and `fire0`. Network loop only.
  2026-11-20: `--left-at t,s,x,y` also puts the pointer at x,y (fractions of
  the screen; from above the middle is the player's own feet), `--left-at` is
  repeatable, and a timed run walks a walk world code steers (core.walk; before,
  steer_input was skipped with no keys). Run on the five cases, under Xephyr
  with small rig mods (scratch, not kept) that put the player in place:
  - chambers' gun: the blue gun from a rig, in 03 facing the panels; the blue
    portal opened on the panel with its rim, the shot heard 0.75 s after.
  - arpg's held button: a class picked on the panel (first click), then 3 s
    held off-centre: 18 moves sent, one every 0.15 s, the body walked 13
    nodes and stopped on letting go.
  - track's power-up: in a kart by --use-at, through the ring's box by
    --walk-path, then the click: "tester used banana", the throw heard.
  - bees' harvest: a right click, not a left one (every bees action is):
    --use-at on a full nest: emptied, stung 20 -> 18 without smoke, the notice
    and the sting heard. The sting peaks at -0.2 dBFS, at the edge of clipping.
- Audio: done 2026-11-19. `--record-audio FILE.wav` opens the device in a timed
  run and writes the mix (stereo, 48 kHz, before the options' volume), saying
  where in the file the run starts; `tools/null_sink.sh` runs it on a sink
  nobody hears; `tools/audio_check.py` gives the level in time and fails on
  `--expect T0-T1` silent or `--silent T0-T1` loud, and lists `--seams`. Seen:
  a dug block heard 0.4 s after the button went up, silence before. The sounds
  themselves Giacomo heard (2026-12-07). yafps' shot
  needs a gun in the hand first (the run holds none, so `fire` returns).
- A 1920 x 1080 Xephyr screen for client checks: on a smaller one the HUD's top
  lines fall off (`Xephyr :5 -screen 1920x1080 -ac -br -noreset`).

## To play by hand (built, checked by script only)

2027-01-01, gravity (asked for on Discord; docs/DIARIO.it.md, docs/MODDING.md "Walking on walls"): `mods/gravity`'s
panels and boots, test chamber 19, `core.body_gravity`, `core.body_down`, `core.player_eye`, protocol 142. Checked by
script, off screen, in a client against a server: floor, wall, ceiling and the fall at the end of the panels; the boots
to a far wall, a ceiling and back, and with quick clicks; chamber 19 from door to door, in a world begun before it too;
dying, lying down, being placed, digging and placing while turned; a turned body seen by a second player. Not tried:
Android, Windows, three players or more. Missing: creatures fall one way only; `mods/miccia/botti.luau` (the rope's
end in first person), `games/track`, `games/soglia` and `games/laboratorio` still put an eye at feet + 1.62, right only for somebody upright.

2026-12-30 and 31, Pepe and Bruno in every world, the house's door and mirrors, the Shoal and the voyage to it, the
sword's blow, hands round the body: what was done, tried and left open is in docs/DIARIO.it.md. Not tried: more than
two players; the voyage on Android and Windows. Open: no scene for the way back from the Shoal; `/go` right after
arriving in a room can answer "Could not go to" and works a moment later (seen in the Shoal, cause not found);
`spin_slash` (ARPG) takes the right hand through the hip for 0.04 s, in the clip itself.

2026-12-20, portals that cut (asked by Giacomo; docs/ARCHITECTURE.md "A portal gun's
opening is flat"): chambers' gun and fixed portals are flat (`core.portal_flat`), a
body, a cube held or pushed is cut at the face and comes out of the other one;
`core.portal_ray` holds the cube through a portal, and picks it up through
one (2026-12-20: the aim follows the line of sight on through the opening; held
through one, the cube is kept out of the blocks at the far end -- put down by a
floor portal it lay half in the floor and showed out of the wall). The player sees themself
through an opening onto the same world in first person too, and what of them is
through one comes out of the other in their own view (Scene::own_part); checked by
script with a wall and a floor portal, not yet by hand. Checked by script in chambers 04:
a walk through both ways (with and without the cube), the eye 4 cm from the face, a
cube held through the blue shown at the orange, one pushed in coming out, one left
half in resting on both floors; tests/portal_math_test "flat openings". Not seen
with a player: carrying through a floor portal, gel levels, two players. Missing:
what sticks out of the far end pushes no other box or player there (Valve's shadow
clones); a cube turned wider than the hole jams on the jambs; the lab's gun portals
are still doorways; of the fx only `"field"` and `"aura"` are cut and carried to the far end.
Later the same day (docs/ARCHITECTURE.md "Seen through a flat opening before the server
says so"): the eye drawn through before the server's crossing (no lurch, no huge held
cube: confirmed by Giacomo in play under tools/track.sh), flat floors crossed by the eye,
no push at a flat wall hole's edge, light drawn after the openings in every pass and the
field cut per pixel at the face (confirmed in play).

2026-12-09, the progression (docs/PROGRESSION.md), asked by Giacomo: copper tier,
gold level 2, obsidian from lava + water and level 3, monsters by ring, mining XP,
the enchanting table's Repair, the jetpack's fuel, mods/oil, the worlds' gifts,
the economy's taps, four goals. Checked: typecheck (197 files), every world loads
(tests/mods_smoke.sh), lang_check 0 missing; scripted: 18 crude cells pumped into a
tank and through 4 ducts to a refinery (6 canisters, 3 bitumen, 5 coal burned), a
well at seed 7 (88 cells, seep, tar), monsters' health on hard (25/20/15), the
obsidian recipe registered. Not seen with a player: the jetpack's airborne test,
warnings and gauge; drilling by right click; the pump on water and lava; asphalt;
Repair (table) and mending (crafter); gold's draws; the defense's 20 minutes.
Missing: real models for the oil machines (textured cubes), ducts that join, a
tank's fill drawn. Water on lava (mods/lakes): flowing inferno lava running INTO
water is not handled (only water arriving, and a bucket of lava poured).
Biofuel, empty canisters, refinery into a tank, kart fuel, oil icons, a torch from
the left hand (2026-12-11): headless, 64 wheat + empties made 4 biofuel canisters, 3
crude from one tank made 6 fuel in the other (that tank kept for crude); in Xephyr a
torch put from the left hand (5 to 4). Not seen with a player: the kart's fuel, the
jetpack and kart handing empties back, drawing a canister off a tank, the icons in
the client, a torch on a wall from the left hand.
Held models and icons (2026-12-09): ~200 made by tools/make_held_models.py and
textures by tools/make_oil_textures.py and tools/make_more_block_textures.py, seen
only in Blender previews, not in the client. Each circuits gate model carries
copies of its three pictures (60 small PNGs in mods/circuits).
Copper models/icons are the iron ones recoloured (tools/make_copper_models.py,
run after the iron ones change). Durabilities are written twice (mods/enchant,
mods/villagers/trade.luau).

2026-12-05, asked by Giacomo:
- Scala quaranta (`mods/scala`): its own 2x2 table (craftable, and one laid
  on the sandbox plaza at spawn +4 +8), two French decks and four jokers,
  2-4 players, bots in the empty seats. 60 bot-only matches headless: 108
  cards always accounted for, every meld valid, no hand stuck. Seen in
  Xephyr seated with three bots (fan, stock, discards, melds, seat labels).
  Not played by hand: picking cards, laying melds, attaching, undo, the
  view from above (V), the menu. Rule added for a real deadlock (two players
  each holding only a joker, the table all full sets): at the third time
  the stock runs out the hand ends, closed by nobody, everybody pays.
  Faces in the held fan look greyer than those on the felt.
  Dragging a card in the hand moves it (client only, the order kept across
  draws; what comes in goes to the right; a new deal or an opening taken
  back is sorted again): seen in Xephyr in the view in hand, not from above.
  Cards have round corners (tools/make_card_models.py, both decks); the
  joker wears the game's cube (tools/dist/icon.png) under its hat. "How to
  play" in both menus (scala; cards: one page per game), seen in Xephyr for
  scala only, in English: the Italian lines are longer, not looked at.
- 2026-12-05: the French card table (`mods/french`): a framework (seats,
  menu, store, lines in 500-byte pieces, camera, hands, flights, buttons)
  and seven games, one module each: burraco, canasta, machiavelli, Texas
  hold'em, blackjack, hearts, klondike. Bot-only matches headless for all
  (cards always accounted for, every meld valid, chips conserved in
  hold'em; the hold'em evaluator checked on 12 hands). Seen and clicked in
  Xephyr: hearts (pass, play), klondike (turn, move, from above), hold'em
  (whole hands to the showdown, both won and lost), burraco (draw, set,
  discard; the pozzetto taken by laying out), machiavelli (lay a run, Done,
  take a card off the table, Undo), blackjack (a whole hand), canasta
  (taking the pile to open with two melds), the menu's game page and rules.
  Not played by hand: a whole hand of burraco, canasta or machiavelli.
  Bots (2026-12-05, second pass): hold'em plays by equity (100 random deals
  a decision; checked: AA 86% heads-up, 72o 35%, AA 57% against four);
  burraco keeps wild cards for a burraco and does not discard what the
  others can add to their melds; canasta opens with wild cards and by
  taking the pile (a third of its hands had ended with nobody open: now
  6-8 hands a match, all gone out), does not discard ranks the others
  have laid down; machiavelli borrows a spare card off the table to finish
  a pair. The machiavelli bot's refused moves were two runs sharing one
  ace (A-2-3 and Q-K-A from the same card); burraco's bot had the same
  slip (the server refused it there too). Fixed in both.
  Card names, seat names and every text of the games are in it.txt/pt.txt
  (whole-text patterns: see the block at the end).
  2026-12-06: drag and drop. A card held down in the hand follows the
  cursor along it, the others making room (scala and the French table; a
  click without moving still picks it). Klondike: press on a card, drag,
  let go where it goes (the cards ride under the cursor, the card under it
  is not enlarged meanwhile); click and click still works. Klondike's view
  from above is nearer (a game may ask for its own camera: client.above).
  Seen in Xephyr: a hearts hand reordered by dragging, klondike 4 onto 5
  and an ace onto its foundation by dragging. Scala's hand drag is the
  same code, not looked at.
  Then: a card let go on its place flies on from there (D.carry, kept
  under the cursor until the answer); a double click sends a card up to its
  foundation; turned cards fly off the stock (D.source) and a card's old
  place, not drawn for over half a second (an old deal, back in the stock),
  is no longer where it flies from. Seen in Xephyr: double click on an ace,
  a turn off the stock frame by frame, 5 of clubs dropped onto the 6.
  Then: the wheel zooms in on the felt under the cursor (French table and
  scala, eye view and from above, down to a fifth of the distance; the
  wheel back out ends at the view as it was, V or a new game resets it).
  The engine now hands the wheel to the world's code (wheel_up/down)
  while core.fixed_view is on, instead of turning the bar. Zoomed in at
  the eye the hand is behind the camera: zoom out to play from it. Seen in
  Xephyr: hearts zoomed on the middle and on a neighbour's cards, back out;
  klondike from above.
  Then: the middle button held leans over the table (its own key,
  french:lean / scala:lean, movable in Controls): the cursor up the screen
  takes the head forward over the felt looking down, sideways along it;
  let go, back in the chair. Works on top of the zoom. Seen in Xephyr
  (hearts: forward, sideways, back).
  Then klondike: no card lifted to the eye under the cursor (client.flat);
  with every card face up (and the stock empty, three at a time) the
  cards go up by themselves, the lowest first, one every 0.2 s (S.auto
  may return the wait). Runs already moved together; seen again in
  Xephyr on a set-up deal: Q-J onto a king, K-Q-J into an empty column,
  then the finish by itself to "you have won".
  Then: a dragged card keeps the place under the cursor it was taken by
  (no jump to its middle); seen in Xephyr, a run taken by its top edge.
  The dragged card rides above the others, and the cursor was read on the
  felt: the card drifted ahead of it. D.cursor(a, layer) now reads it at
  the card's height; seen in Xephyr, the same spot of the card under the
  cursor at both ends of the table.
  A drop near a place the pick may go counts as on it: the nearest column
  that takes it, anywhere along it or up to 0.2 below (a card and a bit),
  or its foundation, from the card's middle; nowhere near, the old rule.
  Seen in Xephyr: Q let go under a king, off the card, went on it. The
  foundation side not seen.
  A card let go now always flies to its place: a flight wanted more than
  0.15 of way (the hand's rule against short hops), so a drop near its
  place jumped there; a carried card is marked loose and flies however
  near. Let go where it may not go, it shakes side to side (0.45 s) and
  flies back, with nothing asked of the server. Both recorded in Xephyr
  (ffmpeg x11grab, frame by frame).
  Cards with nothing to click (hold'em's board and showdown, blackjack,
  the hearts trick) now rise under the cursor too, to be read (a "look"
  hit that clicks pass over; Giacomo: hold'em's cards did not rise).
  Seen in Xephyr on the flop.
  2026-12-06, Giacomo: Options in both tables' menus, each player's (kept
  by the server under their name, "opt" to their machine): card rising in
  the hand on/off and a little/a lot (0.02/0.05), rising on the felt,
  the name under the cursor, flights normal/fast/slow/off, dragging in the
  hand. Seen in Xephyr at the French table (panel in Italian, name off,
  rise a lot); scala's the same code, not looked at.
  Scala: a set of all four suits without a joker goes to the discards at
  the end of the turn (at the discard, so an opening can still be taken
  back), under the card discarded. 40 bot-only matches headless: 232 sets
  cleared, 108 cards always accounted for, none left on the table.
- The chess table on the plaza had been at spawn +3 +3, inside mods/pipes'
  demo (x 65.., z 45..67), which cleared it on the second tick of every new
  world: moved to +3 +4. Worlds that already laid it (storage "plaza" 1)
  are not touched.

2026-11-28, asked by Giacomo:
- The portal track (track_core PORTAL_LAP, track_game key "portal",
  `/track portal`): two lanes south west of the paddock (x -64..71, z
  -240..-57), reached west then south from the paddock's west end. A finger
  out of its south side (a hill down, a hairpin, a jump back); a fixed portal
  pair across its LEFT lane skips it. Scripted on a server of the track room
  alone: a lap through the portal 39.9 s, the long way 59.0 s. Where the
  scripted driver already steered for the far side 2.5 m before the mouth it
  came out turned west, went back in and was put back on the road: a person
  driving straight in was not tried. Not driven by hand, not looked at.
- Skins in every room: rooms the rooms file starts later (custom tracks,
  home-*, platformer, shmup...) now get the `rooms = all` add-on mods
  (lizard, fox) as the rooms the server started with do; before, a player
  who picked one was the robot there. And a person seen through a mouth onto
  another room is drawn in their livery (colours, extras, species style),
  what they wear and hold -- before, only the species' body in default
  colours. Built; not seen with two players.
- For add-ons (2026-11-28): a block's or item's picture beside its mod's
  init.luau is served when the world's packs have none (decor's bricks seen in
  Xephyr); track_game:kart_part adds a garage variant (kartflag's flag logged
  as joined; not picked in the garage by hand).
- Launcher Paths page (2026-11-28): opens the mods folder, the worlds and
  game.log; keeps more folders of mods (~/.cubes-and-portals/mod_paths) the
  client gives a world as --user-mods; Mods can link a dropped folder instead
  of copying it. Seen in Xephyr (page, two-click x, "(folder)" rows); a world
  started with the add-ons repository as a path loaded them, no "no mod.conf"
  (folders without mod.conf or .luau are passed by). "Open" buttons not
  clicked (they call the system's file manager); the flatpak sees only its
  own folders, so a path outside home may not load there -- not tried.
- Two copies of one mod (2026-11-28): one loads, by one rule in server and
  launcher (mod_copy_wins: game's, newer, first given); a link to a folder
  also given loads once. Seen: the log lines, the launcher's marks and detail
  line, Replace by --add-mod --replace. Replace in the window not clicked.

Shortcuts to each place below (2026-11-27): `/go ROOM`, `/tp`, and one admin
command a world (`/chamber`, `/labphase`, `/track`, `/arpg`, `/backrooms`,
`/inferno`, `/parkour`, `/plat`, `/shmup`, `/skies`, `/defense kit|turrets|wave`,
`/cursedghost`), in docs/COMMANDS.md. Each run headless once without a mod
error; where they put the player not looked at by eye. `/go` sends to a room's
spawn only (an X Y Z carried across rooms was dropped: no way to check it).

From docs/IDEE.it.md (2026-11-24), each checked by script on tools/track.sh:
- Ghosts of your own, /ghost, /laps: a lap kept as ghost@racer (136 places,
  20.241 s); `/ghost mine` sends the player's own ghost and not the record's.
  The two commands were not typed by hand (no chat in a timed run).
  Kept in both Inferno rooms, drawn the right way and tipping with the
  chassis: seen by Giacomo 2026-11-30. The grand case (a lap begun by taking
  the line mid-lap) by typecheck only.
  2026-11-30, seen: in the Inferno's room the ghost had no driver (the robot
  is "robot:robot" there, not "track_core:robot") and went slower than the
  lap (the record ghost was paced to the engineer's 32 s: 19.9 / 32 = 0.62,
  even with the key). Now the robot is found by either name, and the ghost is
  the engineer only while the trial is still to win.
  The engineer's time is 24 s since (Giacomo's choice; site trials 30.4 to
  22.8 s). Not yet seen.
  2026-11-30, Giacomo: the hunger and experience bars popped up crossing from
  the track into the Inferno. The track world now loads mods/hunger and
  mods/enchant too (both depend on nothing now: enchant's table recipe and
  furnace:xp are taken up at core:world_ready where their mods are). Seen in
  Xephyr: both bars on the track; the table's recipe and the furnace hook still
  there in the sandbox and the Inferno. A crossing by hand not yet seen.
  2026-11-30, Giacomo: the first crossing into another room stuttered, and a
  kart stumbled coming out of the portal track's pair. Measured (CNP_HITCH_MS,
  Xephyr): entering a room the client read the player's species and all their
  extras in one frame, 310 ms (the track's 85 robots); now under the per-frame
  time like every model, and already while the room is seen through the
  opening. Sandbox -> track -> sandbox twice: no crossing frame over Xephyr's
  usual 130-170 ms. Still on a first join: the sandbox's atlas, 160 ms. The
  kart: a chassis made again at a crossing had its wheels standing, a brake of
  2 m/s and the nose down for 0.13 s; now they turn at its speed
  (physics_box_test). Neither seen by hand yet.
- Scripted laps of every track (2026-11-30): each track's `line` in
  track_game (also what a driver bot would follow), `tools/track.sh --lap
  NAME[:LAPS]`. After a jump (a portal) the driver goes on from the nearest
  leg ahead, not back to the point it was carried past. It now slows for the
  bend after a point instead of to a stop, and a fast crossing sends the pose
  where the step went through the opening (frame A refused a kart at 25 m/s).
  Xephyr laps: loop 19.1, ring 14.2, grand 27.5, inferno 26.2, portal 20.2 s
  (through the portal).
- Loops and wall rides for the scripted driver (2026-11-30): a loop's top is
  "x,z!" in a line. Round it the wheel follows the lane the loop goes over
  (read off the chassis's nose, how far round it is, steered by the chassis's
  own right), the nitro into it; on a wall ride it holds the leg at the height
  the road had. No slow-loop help in the physics: the driver does them at a
  player's speed. Bug found: the loops track's tall-left line stood at x -76,
  where no kart crosses it upside down -- no lap of that track was ever timed;
  now at -68. Braking is v^2 = at^2 + 2*12*d (it hit the Inferno's square
  corner at 20 m/s). Loops track 3 of 3 runs timed, 26-28 s; ring 3 of 3
  clean, 13.3-13.6 s.
- A kart stuck at a wall corrected each second (2026-11-30): a creature's
  blow sent its knock without allowing it (sessions.launch, as every other
  push does), so each blow's put at 4 m/s was refused. Now allowed: a kart
  parked 70 s in the Inferno among creatures, no correction. The scripted
  driver backs off a wall it is stuck against. Giacomo's loops laps checked:
  23.6 and 20.4 s, the track's ghost now.
- CI red for five pushes (2026-11-29/30): lang.cpp's with_keys/tr_text had no
  declaration (-Wmissing-declarations), a warning locally and an error in CI's
  CNP_WERROR=ON. Fixed (static), and CNP_WERROR is now on by default in a git
  checkout (CMakeLists.txt), build/ and build-release/ switched on; the Debug
  build then stopped on a GCC 13 false alarm in png.cpp, rewritten.
- Kart sounds (2026-11-30): core.sound_loop_pitch (protocol 132); the engine
  at one gain, pitch 1..2.6 with speed; start.ogg on getting in (held 1.4 s);
  skid.ogg while sliding over 2 m/s. Recorded on a ring lap: engine -26..-27
  dBFS throughout, 60 -> ~150 Hz. Not heard by Giacomo yet.
  2026-12-06, Giacomo: "troppo artificiale, soprattutto ad alti giri". Now a
  two-stroke of five loops (tools/make_kart_engine.py, engine1..5 at 3000,
  5000, 7500, 10500, 14000 rpm): a pulse a turn with jitter and missed
  firings at tick-over, rung through fixed resonances (140, 330, 780, 1900
  Hz) with a rasp; track_game's MOTOR plays the two either side of the revs
  by equal power, each pitched at most ~1.25. Players' and bots' karts.
  Ring lap recorded: -27..-29 dBFS (MOTOR.GAIN 0.5). Previews in
  ~/dev/CubesAndPortals-extra/sound (the old and the new on the same rev).
  Not heard by Giacomo yet. mods/rewards' kart keeps the old engine.ogg.
  Then: "è migliore ma si sente che è troppo sintetico". Generated instead:
  ElevenLabs sound effects (12 takes, idle/medium/high; liked best) and
  Stable Audio Open (local sfx-gen, CPU, ~6 min a clip; liked less), in
  ~/dev/CubesAndPortals-extra/sound/. The takes do not differ reliably in
  revs, so two loops (tools/make_kart_engine.py): engine_idle from minimo_2,
  engine_drive from medio_3, faded over the first quarter of the speed,
  drive pitched 0.8..1.6. Ring lap: -32..-33 dBFS (MOTOR.GAIN 0.6), lower
  than the synthetic one as Giacomo asked. Licence: ElevenLabs free plan,
  not for commercial use (games/track/CREDITS.md): a paid plan before any
  commercial release.
  Then "alza leggermente": MOTOR.GAIN 0.75, ring lap -29..-31 dBFS; start.ogg
  peak 0.85 to 0.24 (tools/make_kart_sounds.py), from -16 to about -27 rms,
  so it no longer bangs 17 dB over the engine.
- Block outline (2026-12-06): Options > Video "Block outline: on/off" and F9
  hide the aimed block's outline (saved as `outline`); the ghost of a piece in
  hand still shows. F9 checked in Xephyr (options file 0, then 1).
- Races (2026-11-30): Space at a start line opens solo / bots / players. Solo:
  on the line, count 3, laps as before. Races: 3 laps from a random grid of 6
  (5 bots, core.craft "kart" = a player's kart, driven by the scripted
  driver's logic in Luau along each `line`). Bots on all five one-room tracks
  finish (Xephyr: loop ~56 s, ring ~44, grand ~88, loops ~77, portal ~57);
  the ring's wall still puts back a few when they bunch. Players' race checked
  with two clients (61.4 / 62.6 s). Not seen by hand yet.
  Then (same day): bots on the Inferno track too, across the rooms by the
  shared store ("track_bot:<track>:<n>", relay_step in the Inferno's room);
  a players' race keeps a member who drove into the other room (carry's 8th
  field, `away`). Bots in their own paint (core.ecs.wear, protocol 132: a
  Thing dressed), take boxes and use what they roll, are hit by shells,
  bananas and the lightning, keep lanes (+-1.2 m) and slow behind a kart.
  Space at a line is claimed (no hop). Xephyr, 5 bots each: every bot
  finished on all six tracks; the ring still puts back ~5-8 a race.
  Found: track_game's road table was empty in the Inferno's room.
  Then (2026-12-06, from Giacomo's race): the Inferno's half had no places,
  minimap or board, the track's minimap had nobody in the Inferno, no podium
  (its "none" was kept from before bays), and a checkpoint timed after the
  race. Now track_game/sync.luau (init.luau was at the type checker's limit):
  race_in / race_out / race_res / race_fx<t|i> in the shared store, 4 Hz;
  the Inferno runs a "relay" race (its bots and racers), so shells, bumps,
  boxes and the lightning work on that side; lightning and ink reach the
  other room, a blue shell for a leader over there comes out of the mouth
  (B or D); a bot keeps its power-up crossing; rows of 3 boxes on 8-wide
  roads (2 sat either side of a bot's line). Podium at the finish only, karts
  held while it shows; who was in the Inferno when it ended gets board and
  podium on coming back (`gone`, carry's 9th field `fin`, two minutes; the
  track waits that long). Xephyr, inferno::bots twice: HUD and minimap in
  the Inferno, podium, bots' items at x -165.
  Giacomo's next race confirmed the minimap, places, board and checkpoint;
  still wrong: bots in the Inferno drove on no kart (track_game loads there
  before inferno_track registers the model: looked up again in make_bot),
  and no podium (its own steps made Pod.fits refuse its place once the store
  lost it). Now a racer still in the Inferno when it ends is sent back on
  foot (core.room_send, carry "podium <ti>"): board and podium camera on
  arrival; an on-foot member is not dropped once it is over; those in the
  Inferno at time-up are on the board. Checked in Xephyr with a forced end
  (bots one lap, time-up while away). Not checked: a blue shell crossing.
  Then the winner, driving back into the Inferno before the race closed, was
  sent back to the portal on foot: the board still out there counted as not
  yet told (Sync.arrive marks it seen on arrival). Typechecked, not replayed.
  Then: loops and wall rides with a back 0.4 deep (piece_triangles); all kart
  bumps in track_game (half the knock each, along the road when tipped over
  0.3 pitch / 0.35 roll, a box test by the karts' size); the engine leaves
  kart machines alone; a bumped bot holds its wheel 0.6-1 s; lanes 1.8 apart
  on roads 14+ wide only; "PRESS SPACE" over a line with no lap; 25 m off the
  line leaves the race / stops the lap. Xephyr, 5 bots: ring 6 put back,
  loops 2-5, grand 2; every bot finished but one on loops in one run.
  The loop's depth not checked by eye: Giacomo to look.
- Track, 2026-12-01: a race ends when the players finish (bots still out
  placed by their run); bots set off forwards (their stuck check counted the
  held count: they backed off the grid); a bot's kart held to a loop or wall
  at any speed (Player::wall_at_any_speed, never a player's) and bots ignore
  a stalled kart ahead (no train at a loop). Blue shell (shell_blue, winged,
  flies at 34 m/s for the leader, bursts 4.5 round, blast.ogg), bullet (3.5 s
  on the track's line at 33 m/s, let go before a loop, not on the Inferno
  track or a player's own); the lightning's bolt from the sky and its static
  (zaps, render.fx bolt/sparks/glow). Xephyr, 5 bots: every bot placed on all
  six tracks; the ring still puts back ~10 a race, most at its first corner
  in the crush after the start. Not seen by hand.
- A race's finish on the screen (2026-12-01, Giacomo: "after 3 laps I do not
  see the race end" -- the server had him 1st at 71.7 s, but only a notice
  and chat lines said so and the lap clock ran on): "finish" stops the clock
  and shows FINISH, place and time; "results" puts the race's board in the
  middle of the screen for 10 s. Seen in Xephyr. Not seen by hand yet.
- The podium (2026-12-01): track_game builds one by each start line once it
  is in memory (stored as "podium[:key]"; a hillside's own stone cut back,
  never road or paddock): all six tracks got one on a fresh world. At a
  race's end the first three stand on it as robots (bots' and players'
  karts in their paint in front), the winner plays "trophy" wearing
  track_core:winner_cup (tools/make_robot_trophy.py, bound to hand_R; a
  piece named "robot_*" is taken for a vehicle part and not drawn), the
  others "podium_wave" (tools/make_podium_clips.py); members' camera on it
  until the race is cleared, 10 s. Client: a thing holds no tool, and a
  wheeled thing that is no machine has nobody sat in it. A player's figure
  is of their species in their colours (core.ecs.livery, protocol 133), a
  parked kart wears its garage parts, and a local world keeps a thing's
  dress and look (core.ecs.wear/livery there too). Seen in Xephyr with the
  ceremony forced by a test hook (a frog in its colours with the cup, a
  kart's wing): the scripted driver got lost in the race. A custom track
  gets a podium too, if there is room.
- A player's own room as a platform (2026-12-01, Giacomo: "credevo solo una
  stanza sospesa nel vuoto"; then "la stanza personale parte come una
  piattaforma 16x16 aperta. sta al player costruire"): mods/home, in a room
  made from now on (no "door" in its store yet: "void" set), turns the ground
  off (core.mapgen_core(false), core.mapgen_only("home")) and lays a 16x16 of
  home:floor one under the spawn. The template home-* gets no-plaza (the
  client writes it at every start; tools/track.sh adds it to a rooms.conf of
  before): with a plaza the sandbox's mods set a creative box, a garden's
  glass and woods round it in the air. A room made before keeps its world
  and plaza from its file; the spawn is the same without one. Seen in Xephyr
  on a copy, entered by a hook not committed (core.room_send from the
  sandbox): the platform, the door, the trophy shelf, nothing else within
  40. Falling off is the void's; the sandbox's first goal ("break a log")
  has no tree there. Parked (IDEE.it.md): a parallel sandbox made on demand.
- Built once by the store, the ring and the grand circuit too (2026-12-01):
  both were laid again at every start their check cell was not loaded yet,
  the ring cleared of everything in its squares (its podium with it). A world
  whose corner is loaded and laid just takes the key; otherwise laid one last
  time. Two starts on one copy of Giacomo's world: the ring's podium rebuilt
  on the first, left alone on the second.
- "AT A START LINE PRESS SPACE" (2026-12-01): for 8 s after getting in, then
  only within 30 of a known start line (TRACKS' first gates: custom and level
  tracks are the server's only, and their lines say "hint" when crossed). It
  was over the whole paddock and the drive-through's lane.
- Food in hand and a right click on the kart or the fast food's counter
  (2026-12-01): mods/hunger took it as eating (core:used at -5), and with the
  drive-through's burger in hand the kart could not be got into. Both
  handlers at -10 now. Doors and the like still eat; not looked at.
- The paddock's fast food (2026-12-01, Giacomo: the snack stand to be "un
  vero e proprio fast food con il drive through"): track_core builds it once
  (store "fastfood"), x 81..88 by z -24..-16 west of the way in, the old stand
  at 88 -30 taken away; the counter (snack_stand blocks) opens a menu --
  burger, sandwich, fries, soda (mods/hunger: 8/9.6, 6/7.2, 3/2.4, 2/1.2) --
  that hands over what is clicked. The lane x 90..92 east of it, from an arch
  (DRIVE THRU, three blocks, read from the south) at z -31: track_game says
  where a driver not in a race stopped ("track_core:drive": board z -30..-23.5,
  window -22.5..-17.5, under 2.5 m/s; "away" only once out of x 87..96 z
  -34..-14, a braked kart rolls back), the board's menu builds an order (6 at
  most), the window hands it over. Textures and icons in
  tools/make_track_icons.py. Seen in Xephyr: a scripted kart ordered burger,
  fries and soda at the board and was handed them at the window. Not tried by
  hand; whatever a player had built in x 80..94 z -32..-12 is cleared by it.
  Its blocks were ff_* for a day (CI's lang_check: "Ff red" in the bag, the
  menu untranslated); named red_panel, menu_board, grill... since, the old
  names aliased -- a copy of Giacomo's world, built with them, loads with no
  unknown block. Tried by hand by Giacomo (the evening of 2026-12-01).
- Three track bugs from play (2026-12-01, Giacomo):
  * Portal track, the kart sometimes starting again from standstill after the
    portal: the client carries the body on to where the opening's image had
    the eye (ahead_of_crossing, up to 0.75), the server took a kart's put
    only within 0.5 of where it put it (put_fits), and refused with no
    chassis copy yet it corrected to that spot stopped. His log had it twice,
    0.57 and 0.56 ahead. Now 0.8 (kPutAhead), and a refused put after a
    placement corrects to the placement at its speed. Read from his log; not
    reproduced by a scripted crossing.
  * Podium out of sight: Pod.sight -- the camera's cell and those round it
    free, nothing solid over the steps up to 64, nothing on the line from the
    camera to each figure. Pod.find wants it; a kept podium that fails is
    taken away and found again; with `bay` (the dig pass) the ground's own
    between the podium and the road and either side goes, up to 24, open to
    the sky. A slot cut along the sight line only was tried first: the
    camera looked down a tunnel. On a copy of his world: portal (behind the
    hill, now in a bay), inferno (a cutting: no place free at all, now a
    bay), loops (under the loops, dark: moved to 9 20 42), loop, grand,
    ring all seen in Xephyr with the race ended at the first finisher by a
    hook not committed.
  * The ring's podium had no steps: track_core paves the ring again at
    every start when its check cell is not in memory yet, and the podium is
    inside the ring's squares. A kept podium without its gold step is built
    again (each start, for the ring). The paving itself is unchanged.
  * Camera stuck on the podium after getting out: "podium off" went only to
    the members at end_race; Pod.leave sends it to whoever leaves during
    the ceremony. Not tried by hand.
- Race minimap (2026-12-01, Giacomo: 4th on grand without seeing who
  passed -- his third lap 50 s against 23, two lightnings, ink, off the
  road; a "kart behind" bar was tried and dropped for this): with the
  places, 4 a second, each member gets "mm <track> x,z,k;..."; the HUD
  draws the track's `line` (points every 2 m, north up) and the dots, the
  own one from core.player_pos. Tracks without a line (custom) get none.
  Seen in Xephyr on grand, loops and ring with bots.
- The bullet's model (tools/make_track_items.py, 2026-12-01): a black bullet
  with eyes and fins; a kart (player or bot) is drawn as it while it flies.
- tools/typecheck.sh had been checking nothing since the Luau update of
  2026-11-22 (the checker refused --definitions; "0 type errors" every run).
  Fixed, fails on the checker's own error now; 27 errors it then found fixed
  (track_game, arpg, backrooms, chambers, defense, front, skies, enchant,
  maps, villagers -- annotations, no behaviour changed; ctest 19/19).
- Food on the track (2026-11-30): a snack stand in the paddock (88 -30) hands
  out sandwiches (6 food, 7.2 saturation), and driving a kart no longer costs
  food -- every metre at a kart's speed was a sprint's, about 15 points a lap.
  Not seen by hand yet.
- Several tracks of pieces with owners: the old single track moved over as
  nobody's (custom4). Putting lines down by hand, eight a player and "That line
  is X's" not tried.
- Shortcut portals: a pair on the loop's south straight, the kart went from
  48.7 to 81.1 keeping its speed (about 20 before, 16-19 after). The tool's
  clicks not tried by hand; a lap with it came out 21.08 s against 20.24
  without (the scripted driver, not the crossing).
- Minimap: drawn in survival (coast, snowy forest, the deep one's ores; fps 11
  with and without in Xephyr). The seeking minimap's hidden-portal pins and the
  recipes not tried.
- The summit's portal only in winter: not run (/season winter, then summer).
- --block-history off by default: not run.
- --map-tiles: run on worlds/play's sandbox (4 tiles, 1.4 s), looked at; the
  page's zoom and coordinates not tried in a browser.
- Backrooms hotel and party, the deep backrooms: shots of both (themes forced
  everywhere in a scratch copy); in the deep backrooms a doorway walked into
  came out at its random partner's, 33 and 110 m away, both on the party's
  floor. Rooms wired (backrooms opening 2 to backrooms_deep). Not walked: the
  pink door in room (-6, 5) and back, a shift of the links at ten minutes,
  balloons and cakes (not in a shot). Nobody lives in the new levels yet.
- Tower defense (games/defense): run on a server of its own with a client in
  Xephyr and a scratch test block (turrets and a barricade wall set by the
  test): waves 1 and 2 walk the route stop to stop, the turrets kill them, the
  portal turret sends one back, a wall that shuts the way is refused; taken
  away at 40 s, the monsters get to the crystal and it breaks at wave 3 (the
  record kept, the field cleared). A monster that fought the test's idle player kept it busy behind
  the crystal for minutes: now no fight within 4 of the crystal's way in, and
  at most 10 s anywhere. Not tried by hand: the
  benches' panel, an upgrade, putting a turret or a barricade down with real
  keys, a boss wave, two players. Friends' ranking (from IDEE) not done: the
  records are the field's and those of the players here.
- Tower defense turrets drawn alive (2026-11-24 night): a shot of five
  turrets with fake shots sent every 0.15 s (streak, fire ring and flames,
  frost, a lightning chain) and of one turned to a zombie during a wave.
  Then aiming at the nearest monster, the crossbow and the portal's ring
  turning on a still base: four crossbows with fake targets four ways, seen
  from straight above, each bow towards its target. Not checked: the
  portal's two swirls in a shot.
- Tower defense aim modes: in a wave, each of the six modes' pick logged
  against the seven monsters in reach (distance, progress, health): all
  right. The panel's buttons not clicked by hand.
- The newlyweds' worlds (games/cimitero, games/wasteland, 2026-12-22): checked
  with a client in Xephyr: every place seen; both gates on the plaza opened
  and walked through; the gravedigger's and the mechanic's talk; one soul led
  home (degree C, brazier lit); the list read, one guest named and killed; the
  fort's raiders attacking, beaten, running; spectres, gargoyles and stone
  brides coming. Not tried by hand: the shops, the scythe's blow, a wrong name,
  either mission to its end, two players at once, the balance of any fight.
  To do: the two bosses, the newlyweds themselves, vehicles, eight missions.
- The cloud world (games/skies, 2026-11-24 evening): islands without end, the
  sky road, villages, updrafts, the Manta at z 420. Checked with a client in
  Xephyr and scratch test blocks: shots of the road and of a village; the sea
  of cloud (core.cloud_sea) seen under the islands; an updraft seen and its
  lift (24 to 60 in 3.5 s); four rods, the low phase with the health bar and
  three owl men circling, the fall with a glider handed over; owl men gliding
  between islands and landing. The Manta now flies head first (the importer's
  quaternions had ignored the half turn). Not tried by hand: a gust on a
  bridge (its ball not caught in a shot), fighting it low with weapons,
  gliding in phase 3, an owl man's panel and trades, the storm glider's lift.
  Shot found: player_launch refuses more than 16 m/s an axis (17 did nothing).
  2026-11-29: squalls guard all four rods from the first strike (1 + players
  each, 2 + players at each strike, 18 at most); the storm glider has its own
  wing and icon; every glider turns at 0.8 rad/s at most (11 m radius level,
  physics_box checks it) and banks up to 29 degrees about the sail. Bank and
  the storm wing tried by hand by Giacomo: fine.
- ctest on :5 (2026-11-24): portal_continuity failed, 85-100% of pixels
  differing. Found 2026-11-25: not the renderer but the rig. Xephyr was at
  1280x720, and since raylib 6.2 (2026-11-22) a window bigger than the display
  is shrunk to it, so the comparison sized at 1920x1080 read garbage (with 6.0
  the window ran off the screen and it passed). --verify now refuses a window
  of the wrong size by name. 19/19 on :5 at 1920x1080. 2026-12-09: on the
  desktop itself the panel made the window 1920x1040; tests/portal_continuity.sh
  now opens its own 1920x1080 Xephyr when Xephyr is there (skips with no
  display), so plain `ctest` passes 19/19 on the desktop. Still wrong:
  --verify-shots writes the window (HUD on black), not the compared buffer.
  mods_play passes (it caught the thunder.ogg link that kept the cloud world's
  code from players).

Played by hand 2026-11-27 (Giacomo): chambers 1-17 (both gels), lab, inferno,
parkour shortcuts all work; the cursed ghost threw him off a cliff. Found:
- Chamber 16 (stuck on the bridge, orange to blue) and the summit's place of
  invisible blocks: one cause, found 2026-11-28 in worlds/track/server.log
  ("told 0 block change(s) from mods, held 503808 back"). Since 34bce99a a
  mod's block changes waited while ANY reliable chunk was unacknowledged, and
  with chunks always streaming (portals' far ends) they waited for ever: the
  bridge solid on the server and absent on the client (corrected 200 times at
  387.54 20.01 11.75). Now held at most 0.5 s, then the chunks they are in are
  sent again on the Chunk channel (after the one in flight). Not yet seen by
  hand; the probe runs never held for ever, before or after.
  Seen 08:15: the bridge now drawn, held no longer huge, but still stuck at
  387.61 20.01 11.76: the server put him back at 20.03 (inside_solid forgives
  the feet's bottom 0.05), the client's box then overlapped the bridge's
  sixteenth (top 20.0625), fell through it to 20.01, refused, again. Now a
  body put back is raised until those 0.05 are clear (check_move). Not yet seen.
  Seen 08:23: put back at 20.07 now, still claimed 20.01 at both portals'
  mouths ("passo ma con difficolta'"). The client's portal_wall_shift took a
  body on the bridge (feet 1/16 over the hole's foot) for one in the air and
  raised its box, so the feet sank through the bridge. Now "at the foot" is up
  to the hole's margin (0.07). Seen by Giacomo 2026-11-28: passes smoothly.
  portallab's wall cases not re-run.
- 2026-11-28, Giacomo saw: the ghost kart tipping, the guardian's bar, /go
  defense, the turret icons and held models. The gel's blue patch there to aim
  at but not drawn, the cave's island only after walking off and back: a chunk
  sent again over one the client had kept its old mesh (install_chunk flagged
  only the neighbours). Fixed, seen 2026-11-30. The fire wave rebuilt as a ball
  landing short of the player, then a slow wall (4.5 m/s) to jump; drops at 0.2.
  Seen: the ball flew, the wall seemed to start at the guardian: landing
  short put it at its feet when fighting close. Now it lands where the player
  stood when thrown, the ball drawn twice as big. Not yet seen.
  Cooked fish was not in mods/hunger's FOOD (never edible): added, 5 and 6;
  bites of 1-2: brown mushroom, honeycomb, sugar cane. Eaten by hand 2026-11-30.
  The fire ball now seen landing where the player stood (2026-11-28).
  Backrooms pools: a ladder in the water left a column of air (a hole in the
  surface). backrooms:ladder_wet is a liquid with the ladder's model (the
  mesher draws both); old pools put right by an LBM. Seen in Xephyr from above:
  the surface whole, the rails under it. Climbed out of by hand 2026-11-30.
- Backrooms 2026-11-28: the endless suburb (level 4, ground 65, only in a world
  --world-top 96: track.sh and the client's rooms pass it; a world made 64
  high keeps its old layout, core.world_height). Seen in Xephyr from over a
  street. Stairs up from the poolrooms, holes down, portals to it: not walked.
  Party clowns (workers): by probe, unseen they reach and kill, seen they stay
  frozen 23 s; no sounds of their own. Smilers put a room's lamps out (2 of 2,
  back on when it left). Balloons are models now. Server fix on the way: a
  server of one world wrote its .shape at 64 before reading --world-top.
  Seen by Giacomo: clowns up in the pools (they hunted up the stairs) and two
  stairwells to the suburb that led nowhere (the suburb's soil at 64 over the
  last flight). Now clowns hunt only on the party's level and are gone off it
  (probe: 3 in the party, 0 four seconds after going up); the soil cut through,
  and an LBM opens stairwells made before (probe: 4 blocked steps a stairwell,
  then 0 on the same world). Climbed to the suburb by hand 2026-11-30.
- Fixed the same day, not yet seen: gel drops at 0.4 of their speed; the
  inferno guardian's bar and fire wave (games/inferno/mods/inferno_boss,
  core.mob_life); turret icons and held models (tools/make_turret_icons.py);
  /go defense landing in the void.

Trophies and the hidden portals (mods/trophies, 2026-11-23): type-checked,
and run 2026-11-23 on a server of seed 1 (a sandbox, the pocket halls and the
home-* rooms, in /tmp) with a client in Xephyr and cnp_join_probe as the owner;
shots in bench/trofei/. Seen working: all five found and built (well -72 16
136, summit -5 41 2 with a cave, lake -78 11 395 under water, hill 16 28 -60,
circle -82 20 -199); walked through the summit's, the lake's (under water) and
the hill's into their places and back; the trophy, a diamond and five rubies
on arriving; Keeper of Secrets with the fifth; the circle open at midnight and
shut at noon, its island's frame putting you back on the land by day; the
shelf in a player's room with the three cups won. Fixed on the way: the
hillside's doorway stood two above the ground in front (now steps of earth),
the cave was dark (more lamps), `/trophies go` looked the wrong way.
Still by hand:
- The well: climbing down the rope and the fall if you jump in (the scripted
  walk only went round its rim).
- A world's trophy through gates:back, the platform game's and the shooter's
  gates included (needs the full tools/track.sh).
- `/trophies go ID [place] [NAME]` and `/trophies home [NAME]` are admin tools
  for this; `/trophies sites` says where each is.

The ending:
- Parkour tower: seven stations, the chimneys' exits, the rope from a beam 13
  up; not re-climbed since ledges are grabbed there.
- Chambers 07-15 with the mouse: aiming, cubes, 11's long fall, 12's turrets,
  13's field, 14-15's stacks; the look out of 11's wall since the change.
- Arena: the seven waves through to the Guardian.
- Inferno: the heart with four braziers lit by hand; a wraith's fireball
  setting a fire; a frame lit in the sandbox since the 1:8 change.
- Arpg: the crypt, the pale shape of a body behind walls (held buttons: by script, 2026-11-20).
- Backrooms: drops and the compass craft; the chute at a real frame rate.
- Lab: every phase by hand (generators, the climb, valves, torch, frost, the
  tunnel by kart); the pit's parkour route.

Survival: the bounce pad; the Inferno's level; a site's own row of chambers,
mirrored ones included (built and walked by script only).

New in 0.21.0-alpha.1, tried by script only (chambers 16 and 17 played by hand
2026-11-30): a chip saved on the bench and put down; a card kept from a hand and given to
the museum; two karts racing (bumps, a ghost); power-ups kept to the track
they are used on (a lightning, ink, a shell from a kart on another track).
The cursed ghost (mods/ghost): by script on flat ground (taken, walked into a
dug pit and towards a skeleton, things thrown out, freed by five clicks, or by two zombies' five blows through core:hurt); its clips (idle, fly,
hold, death) seen in Xephyr only coming at you. Not yet a real cliff or a cave,
nor seen on another player's back, nor its death clip in the game.
The red edge of a hurt: seen in Xephyr with a zombie behind (bottom edge) and on
the right (right edge); not yet a fall, lava or an arrow, nor in the Inferno's
red light.

Track: a drift (Ctrl); a loop and a tall loop; a wall ride; power-ups other
than the banana (one used by a scripted click, 2026-11-20); the item box tool; the dragon pipes' flames in a lap; a kart got
into in the Inferno by somebody who walked there; the kart's first-person view
with the knight.

Front and assault: the plane by hand; the tank's unsticking lift; two players.

Sandbox:
- Pocket hut bought from the mayor and built; a fifth hall wanted at once.
- Rewards after the ending: rope gun, portal gun, kart anywhere.
- Bees: net, apiary upgrades, press (harvest and sting by script, 2026-11-20).
- Museum plinths filled; `core:arrived` on a real crossing between servers;
  friend bag copy between two servers; /mute with a muted player.
- Melon and pumpkin from seed; a chess variant played through; a pony or a kart
  through a local portal pair; walking into a portal that slides past; the
  chase camera at an opening; a zombie hanging (the clip is the robot's).
- A backpack with things in it crossing into the Inferno (OPEN-53).
- OPEN-38 past its 64 MB.

## To hear

Heard by Giacomo, 2026-12-07: the synthesised and generated sounds (weather,
villages, vehicles, worlds, yafps, poolrooms, the kart) and the recorded ones,
clipping included.

The assault's own sounds (2026-12-07, tools/make_assault_sounds.sh; Stable Audio
Open on this machine, its community licence): a stronghold taken, a pylon
down, the shield down, Basoalth's orb, his rising (roar, the roof and the
floor coming in), his steps and his roar when he reels, the way home opening,
a purchase, a builder on a zipline. Not heard yet; the guns and engines stay
the front's.

## From a player's comment (TODO comments from youtube.md)

Done and seen in Xephyr: the torch held (tools/make_torch_models.py) and on a floor, a wall or a
ceiling (mods/torches, side = both: the face clicked found by a ray from the eye); a block that
gives light held in either hand lights round the player (WorldRenderer::hand_light, the world
shader); the left hand (Inventory::kOffhandSlot, H swaps, a square on the bag's figure and beside
the hotbar, drawn in hand_L in first and third person); Options > Controls moves the game's keys
and mods' own (core.register_key), kept in the options file as bind.<slot> / bind.mod.<name>;
assets/lang/pt.txt, every line of it.txt and en.txt (pt_BR picks it from the environment).

Then (2026-11-14): protocol 124 carries a person's left hand (EntityState::off_item), drawn on
everybody's body; the hands' light is a box of cells round the eye (update_hand_light, 48 a
side), spread a level a cell from every lit hand seen -- round corners, stopped by what is
opaque -- read by the world shader smoothed between cells, by the models and the arms, and in the
classic light; the Controls page takes the middle and side mouse buttons ("MOUSE3".."MOUSE5",
core.register_key too), the hotbar's 1-9 and the tools' F keys; README.pt.md.

Left:
- ESC stays ESC, and the left and right buttons stay the game's clicks (not on the Controls page).
- The hands' light is worked out in a 48-cell box round the eye: a lit hand further than ~10
  nodes from its edge loses some of its reach.
- pt.txt wants a Brazilian player's read; the commenter offered.

## Platform game and arcade shooter (drafts)

Roughed out 2026-11-13 (`games/platformer`, `games/shmup`), with three cameras
for a world's code: `core.side_view`, `core.top_view`, `core.top_view_at`. The
same day: a gate each on the plaza's south edge (`mods/gates`, a portal between
rooms: the sandbox's 28 mouths are all taken), both worlds in the rooms file
(written by the title menu and by `tools/track.sh`), pictures and sounds
(`tools/make_platformer_assets.py`, `tools/make_shmup_assets.py`), the
shooter's planes in liveries of their own (`tools/make_shmup_models.py`), and
prize blocks that give a coin.

Checked in Xephyr, the keys sent by xdotool: the pipe, the camera's swing,
A D W in the level, coins, a pig's beat, two prize blocks bumped; a game
started, the fighter slid about, shots, darts shot down to wave 2; from the
plaza through each gate and, for the platform game, back; a world started
from the title menu (`--play-world`) writes both rooms and builds both gates.

Both:
- Not played by two; not played through by hand to the end. Neither gives a key.
- Both rooms start as soon as anybody is on the plaza (every gate is within
  160 nodes of it) and so never stop while somebody is there. Two of the
  sandbox's parked second mouths (17-23) are lent to their gates.
- A survival world has no gate to either: `mods/gates` builds them on a plaza.
- The cursor is free and drawn over both cameras, as over core.iso_view's.

Arcade shooter, 2026-11-14 (`games/shmup/README.md`): a hangar on an island,
F boards a parked fighter, a take-off with the camera swinging from behind to
overhead (core.fixed_view every frame; the cameras' distance now goes to 64,
the field is seen from 50), islands, crests and clouds drawn scrolling by the
client over a bare sea, planes kept to the middle 48 of 80, eight power-ups
(speed, turbo, power, rapid fire, homing missiles, diagonal fire, laser,
wingmen), ten waves, a flying fortress with six turrets and a shield at the
tenth, MISSION COMPLETE.
- Seen in Xephyr, keys by xdotool: the hangar, boarding, the whole take-off,
  waves 4-7 with every plane dropping (TEST_DROPS), diagonal and rapid fire
  picked up, the bomber; the fortress from TEST_WAVE 9 -- shield down and back,
  turrets firing, laser, two wingmen, the win, back on foot in the hangar, the
  high score kept.
- Not seen: a missile on the screen (they flew: the fortress fell faster with
  them); a game from wave 1 to 10 by hand; two players; the gate from the
  plaza into the hangar (the room was started by tools' flags, born in it).
- Same day: an islet with a tank now and then (the islet is the client's, told
  once), planes going down into the sea (a model drawn by the client: turning,
  smaller, smoke, a ring), and the win -- off the top of the screen, a landing
  with the camera behind, on foot. All seen in Xephyr. The falls and the
  landing are drawn after `if phase == "foot"`: whoever is in the hangar sees
  none of it. Not seen since: the fighter falling with its last life only.
- Several players, 2026-11-14: whoever boards joins the game going; per pilot
  past the first, planes take +60%, +50% of them come, they fire +25% faster
  (an estimate, not played). Seen with two clients in two Xephyrs: the second
  joining at wave 3, both fighters on both screens, PILOTS 2, own lives and
  score each. Not seen: the fortress with two; three or four pilots. Each
  machine draws its own islands: two players do not see the same ones.
- Not balanced: the fortress took a life every ~4 s from a fighter weaving
  blind; with every power-up it fell in ~20 s. Power-ups last the whole game.
- A take-off is seen only by its pilot: the others see them stand by the
  parked fighter, then a fighter over the field.
- Up to ~85 shot messages a second from one fully armed fighter (one a shot).
- A saved shmup world keeps the old carrier: delete it (tools/shmup.sh --fresh).
- 2026-11-15, a second level and fewer power-ups: waves 11-20 after the
  fortress, an aircraft carrier at the 20th (500 hp, four turrets, a plane
  launched every 1.7 s, 1 s when half gone, at most 12 up); four new kinds
  (plated planes in files of five along four paths, sweepers, divers,
  gunships); a power-up from 1 plane in 15 (was 6), a whole file, a gunship,
  every other tank, two from a bomber (was three), none from an ace.
  Seen in Xephyr: the carrier launching and firing, sunk, the win and the
  landing (TEST_WAVE 19); the fortress down into LEVEL 2 and waves 11-15
  (TEST_WAVE 9) -- both with shots that took 40, since put back to 1.
  Not played: either level by hand at real strength, so the new drop rate and
  the carrier's 500 are estimates; the carrier with two pilots. `--room
  shmup` is born facing the doorway: walk backwards (S) to the fighters.

Platform game (2026-11-13: two levels, a bonus room, round pipes from
Blender, three creatures from Meshy -- sprout, spikeshell, buzzer, 120
credits; then into 1-1 by a scaling hole that halves the body, a pipe that is
a real shaft into the bonus room and out of it, small/big/fire with mushroom,
flower and fireballs, the creatures turned the right way, and a screen that
scrolls with slack and smoothly):
- Seen in Xephyr, keys by xdotool, some from a body put there by a test line
  since taken out: the drop through the hole and the camera's swing; S on the
  tall pipe, down the shaft into the bonus room and up the far one; a power-up
  block, the mushroom out of it and taken, the growing flicker; a fireball
  killing a sprout; a hit while big back to small with the lives kept; a
  small jump measured at 2.0-2.4.
- Not checked by hand: either level end to end (1-2 never walked whole); a
  sprout or a buzzer landed on; the flower picked up from a block (only given
  by a test line); the half-way flags; 1-2's pole and the way back to the
  room; the bridge pipe open after 1-1; a big body in the shafts.
- 2026-11-13, from play: the pipes' models were half a cell off (a block's
  model is drawn from its cell's corner, not its middle): rebuilt. A body at
  half size hung from a ledge as a body at full size does, 1.85 under its edge
  and taking edges 1 to 2.1 over its feet: the hands now go with
  core.body_scale (core/physics/player.cpp), and a small body steps up onto
  nothing a node high. Seen: the small robot hanging from the tall pipe's lip.
  The server's check (body_at_ledge) still uses a full body's reach: wider, so
  it lets more by, never less.
  Also from play: a big body stuck under the bonus room's hanging pipe -- the
  shaft was shut on its head (it waited for the feet, not the head, to be out
  of the mouth) -- and a big body stopping short of the lying mouth, which
  then never took it up. Both fixed and seen with a big body: down, out, up.
- 2026-11-15: the fire has an aura (a new `"aura"` kind of core.render.fx, drawn on
  this machine's own body only: other players' fire is not shown); a hit with the
  fire loses it and leaves the body big; the pole is walked through, the body slides
  down it and walks by itself (core.walk, which side_view now obeys) into the castle,
  where a portal leads to an alcove behind the next level's start; 1-3, a castle:
  lava, embers, bars of fire, and the furnace (16 heat: a fireball 1, a landing on
  it while its fire is out 4). The bridge pipe leads to the furthest level open.
  Seen in Xephyr from bodies put there by test lines: the aura, both hits, pole ->
  castle -> portal -> 1-2, a tour of 1-3, a bar burning a body down to a lost life,
  coals, four fireballs and a landing striking the furnace, the gate opening, the
  last castle back to the room. Not played by hand: 1-3 end to end, so its numbers
  (embers 2.6 s, bars 2.2 and 1.6 rad/s, the furnace's pace and 16) are guesses.
  A saved platformer world keeps the old levels' blocks: start it `--fresh`.
  Not in a CHANGELOG entry yet: for the next alpha.
- 2026-11-15, later: the pole stands on a base again; the body hangs on it, slides
  down onto the base (1.3 nodes a second), steps off behind it and walks into the
  picture's depth to the castle, which now stands behind the walkway (z 2..4) with
  its door -- the portal -- facing the camera; the way out is a door in the wall
  behind the next level's start. core.walk under side_view now walks any way,
  off the plane too. Seen in Xephyr: 1-1's pole to 1-2. Not seen: the last
  castle's door back to the room (the run was cut short two nodes from it).
- 2026-11-15: the room's door lost its way home for good after a trip far into
  the levels (seen by Giacomo, then made again with the old server): its mouth
  is given back when every player is 160 away, the virtual portals (the hole,
  the castles) took openings 0 and 1 meanwhile, and schedule_mouths read those
  as the world's own pair, leaving no room for a mouth. A virtual portal's
  opening no longer counts as the pair (src/server/main.cpp); seen in rooms-file
  mode: given back in 1-3, given again on return.
- 2026-11-15: a power-up block gives one power-up per player in the level, out
  one after another (0.7 s apart), each as its player would be given; a body
  takes none that would change nothing for it. Seen with two clients: two
  mushrooms, the first player took one, the second the other.
- 2026-11-15: breakable bricks (platformer:bricks, the floating rows and ledges;
  walls and castles are platformer:brick and stay): a big body's head breaks
  one, so does a body grown into it by a mushroom; a small body bumps it. Back
  when the level is new. Checked by server test lines: small bump keeps it,
  growing under the 1-1 ledge broke the two over the head, a big bump broke
  one, a new start put them back. The four flying pieces were not seen (the
  screenshots missed the moment).
- 2026-11-15: every touch of the furnace throws the body off it (8 along, 7 up;
  a landing on it 6 and 10), also while nothing can hurt the body, so it never
  stands inside the stove; not after a hit that cost a life. Seen from the
  server: a big body walked into it lost the size and landed 7 nodes off.
- Other bosses thought of for 1-3, should the furnace not do (2026-11-15, none built):
  a **bell-ringer** -- a huge bell on a chain that swings and drops to crush, struck
  by making it bang into prize blocks; a **lava dragon** -- a head and neck rising
  in turn out of three lava pits, landed on when it dips to bite; a **spiked king**
  -- a giant spikeshell rolling wall to wall, tipped over by bumping the ledge it
  crosses from below, then landed on.
- Bodies and models are dark under a roof (1-2, 1-3): the robot and the furnace
  read as silhouettes against the wall, though the blocks about them are lit.
- The creatures are rigid: no walk, no death -- a puff of smoke where one was.
  They walk a beat and neither fall into pits nor turn at walls. Landing on
  one stops the body's run (core.player_launch sets all of its speed).
- A pipe's model takes the bodies' light, not its cell's, and is darker than
  the lit blocks beside it; from the room's glass the bonus room under 1-1 is
  in plain sight.
- Whoever joins the room directly faces the doorway, not the glass.
- core.side_view keeps the body on its plane by walking it back: something
  that throws it far off (a blast) is not undone at once.
- `assets/meshy/platformer` (three .glb, 9.8 MB, with each one's prompt) is
  not in the repository yet: in, or out as CubesAndPortals-addons/lizard's is, is Giacomo's.

Arcade shooter:
- No power-ups, no bombs, one gun. The numbers (speeds, 0.14 s a shot, the
  bomber's 40) are guesses. Weavers, aces and the bomber not seen in play.
- A hit is a box about the plane, not its shape; shots are checked 20 times a
  second.
- core.top_view flies the body while it is on and F does nothing; getting out
  on the deck on foot is not possible.
- The picture is 16:9's: on a narrower screen the field's sides are cut off.

## Defects

Seen by players first:
- Through a portal, a row of single pixels (sky or black) shows along a chunk
  boundary on a flat floor, near the origin and far out alike (2026-12-07,
  stone floor at y 49 seen through an opening at x 192 and at x 100000).
- First hour, looked at 2026-12-07 (a fresh player on a fresh sandbox, the
  release client in Xephyr, Italian from the environment): the 25 goals' hints
  all match the real recipes (planks, sticks, table from planks via woods, pick,
  bed, bread, rod, map, boat, cart); the next goal shows on the left and the
  welcome notice says how to hide it. Fixed: the F3 debug lines (FPS, eye,
  chunks, in English) were on for somebody with no options yet; now off until
  the options say. The first ~3-4 s after arriving drawn half-made: fixed
  2026-12-07 without an in-game curtain (Giacomo: none in the game) -- the
  title stays ("Entering ...") until the chunks stop coming for 0.5 s and are
  meshed (5.1 s, 172 chunks on a fresh sandbox); /tp, /go and core.room_send
  load the destination first and go after a countdown (3 s, at most 12; /tp
  ready in 3.0 s twice, /go 5.9 s with 164 chunks in hand); the respawn point
  is a standing interest window. Not done: walking the
  goals by hand (a log, the grid, a gate).
- Assault with Marco, 2026-11-25: after a death in the escape the tunnel was
  drawn with holes of lava that the bot drivers drove over (the server had
  laid it again). Cause: a mod's block change on Channel::Block overtook its
  chunk still in flight on Channel::Chunk, the client dropped it (no chunk
  yet) and the chunk then drew the old cells. Fixed: owed changes wait while
  Transport::in_flight(peer, Chunk). Built; not yet seen in a retry by hand.
- Same game: leaving a world while the cursed ghost held you, back there you
  were walked by it with no way to break free (the server had dropped the
  hold, the client's session of that world kept "own 1" and core.walk).
  Fixed in mods/ghost: a player arriving free is told "own 0"; a ghost whose
  host left is let go. Not yet seen by hand.
- Chamber 13, 2026-11-21: walking into a wall portal (south panel by the way
  in) with the cube in hand, the crossing did not happen and the body was left
  half in the wall at 299.84 20 0.01, refused as "inside a solid block" and
  put back there. Fixed the trap (check_move puts a body already inside a wall
  somewhere free); why the crossing stopped is not known, not reproduced.
- Models at join: fixed 2026-11-19, looked at by eye 2026-11-20. A draw that
  misses a model queues it (ModelStore::entry) and the reading serves that
  queue before the table's order. Sandbox under Xephyr at about 9 fps, shots at
  5, 10 and 16 s: the sheep near the spawn is a model at 5 s; 34-35 models read
  ahead for what was in sight, the last 7.5-8.5 s in; all 882 in 23-24 s. At
  5 s the ground is what is missing (holes, black), not the creatures. Also
  fixed: before the media offer landed (it can be read a frame after the
  welcome) the reading ran the whole table against no media -- 925 "not a
  glTF" lines and a "0 from it, all in 0.0 s" -- and started again; it now
  waits for the offer, up to 2 s.
- For about 4 s after a teleport, cave walls whose nearer chunks have not
  arrived show black in the sky.
- OPEN-2: a crossing may wedge the player in the exit block. Never reproduced;
  untried: an exit more than three higher, an arrival inside another body, a
  crossing during the previous one's camera warp.
- After core.room_send's redirect (a client sent from room a to b, Xephyr at
  6 fps), 18 s after arriving the ground to one side still had black patches
  and holes the sky showed through: the black-after-a-teleport below, or
  longer than its 4 s. Not looked into.
- Front: a craft of mass 2500 barely moves on the ground (800 is fine).
- Windows: a crashed client kills its server unsaved.

Engine:
- `relight_around` may give false sunlight in caves taller than 16. Not checked.
- A freely turned portal: its spin does not push a body; edge-on facing up, the
  lowest strip is black (the floor cell across the plane is not clipped).
- Floor into wall: the eye still jumps 0.92 at the crossing.
- More than 32 portals wanted at once: the farthest pair may be half live.
- A moving mouth onto another world is not carried between messages; one moving
  opening is a Portals message a tick to everybody.
- OPEN-38: the temporary file of a world with no file only grew. Fixed
  2026-11-21 (`SpillSpace` in core/storage/column_keeper): a column let go
  again gives its bytes back as a hole, the next one goes in the first hole
  that fits, holes side by side are one and one at the end gives the end back.
  Checked by a scratch run of 200 000 random lets-go over 500 columns (1.6 MB
  at most instead of about 520 MB; all freed, the file's end back at 0), not
  in a game: the file itself is not cut shorter, it stops growing past the most
  ever kept in it at once.
- A sound loop has no pitch: a kart's engine gets louder with speed
  (core.sound_loop_gain, 2026-11-29) but not higher. Pitch needs a protocol bump.
- Coloured light: columns saved before it have none until relit; stained glass
  tints lamplight only, not daylight (a second colour byte a cell); cost not
  measured on the real GPU.
- A tumbling box asleep is woken only by a block changing within 3; one resting
  tilted is stood on as if flat.
- The client's far-key check sits behind the ticket check.
- /mute knows words, not meaning: a mod that rewords them gets through.

Mods:
- Blueprints: the ghost is sent whole on each change; a scaffold tower stays up
  if the server stops mid-build.
- Sky: a meteorite could land in a cave under the player. Fixed 2026-11-21:
  the ground is looked for from 40 over the higher of the player and
  core.terrain_height, and a column already solid there is passed over. Not
  seen in a game (/sky impact needs an admin the probe cannot be).
- Garden: ants overlapped in file; a creature wandering into the door far
  from players despawned. Fixed 2026-11-21, by script only (mods_play's probe
  stands on the plaza): eight lanes, not five shared by two ants each; each ant
  has its place round a flower and the nest; a walk is never aimed within 2 of
  G and an ant's road does not go through it; a bug found outside the garden
  all the same is taken back and comes out again in 2 s. Not looked at.
- Errands: the board showed and did not take. Fixed 2026-11-21: an errand
  nobody has is a button on the board and is taken there as at its giver's
  panel; one's own says to whom to hand it in (handing in stays at the giver).
  Not clicked in a client.
- Paths: a sign where a path ends on a bridge was left out. Fixed
  2026-11-21: the signpost goes to the point nearest the end, up to a third of
  the way in, where it can stand (dry, within 4 of the path). Only for
  ground generated from now: in a world already made, a sign whose new place
  fell in a column already there is still missing. Not seen in a world.
- Caravans: a new village sends none until its chests fill (kept so).
- Helpers, 2026-11-21, by build, typecheck and the tests only, not played:
  - OPEN-58 fixed in the engine: core.keep_loaded keeps at most 256 columns
    for all mods together (a column already kept is kept on, a new one is
    refused and not counted; one line in the log when it fills).
  - OPEN-56: the quarry winds down a turn every 24 layers, 96 deep at most,
    and digs on the side of the base with nothing a player built in its ring
    and the most ground (east when even), chosen once a base (storage `q<n>`).
    Still: ground over the base's level is left standing.
  - OPEN-57: F8 leaves out cells in a liquid as the spawn does (new
    core.is_liquid, client and server). Still: Light up lights only the
    surface, not caves.
- Furnace: an old one kept what was in a wrong row. Fixed 2026-11-21: the
  first tick of each furnace moves fuel out of the ore row and ore out of the
  fuel row, and puts what is neither on top of it (meta "rows"). Not seen on
  an old world. Still no heat gauge: a container has one bar
  (core.container_progress); a second wants the engine.
- Conveyor: ribs made for 1 m/s; a belt a mod writes reshapes late.
- Circuits: a net stops at 4096 cells; dust enters a wire only through a
  repeater or a buffer. Doors read lit insulated wire (every colour) and a lit
  gate whose front faces them since 2026-11-21 (not tried in a client; bus
  gates and cable, sixteen channels, still not).
- Track: shells do not climb loops. Bumps are the server pushing two karts
  apart, a round trip late, not a collision in the engine (OPEN-47).
- Chamber 18 (2026-11-29), the funnel and the angled panel: thrown by the panel into a portal
  in a white soffit, out over a ledge four high; then a portal where the funnel's light meets the
  north wall and one on a post's east face carry the body over a pit to the door, where the light
  lets go (devices.luau: the last cell of a beam not going up drops what it holds). Played by
  Giacomo 2026-11-29 (liked). Since then a body carried goes the way it walks (W A S D, told by
  the client as they change, 4 m/s) and out of the light, and drifts back to the middle slowly
  (1.2 a second a metre) when it stops; Ctrl lets go (until out of the light or standing): seen
  in Xephyr with real keys, out of a lift going up, with Forward moved to the up arrow. In a
  survival site's row since 2026-11-29 (hardness 7), not yet seen built there.
  Standing exactly on the panel's middle (a cell corner) no 1-wide portal is over the body.
- Assault: tanks in the escape are behind the jeep when ripe.
- Lizard man (Meshy, 2026-11-11, an add-on in `CubesAndPortals-addons/lizard`, not in the game):
  seen in a client, on the look pages (title and tools/track.sh's world, its
  three styles) and in the sandbox and the track room of track.sh: walking on
  the borrowed clips, the tail wagging slowly and trailing out of a turn; cap,
  top hat, scarf and frill on. The bow tie and medal in Blender only, and the
  tail's lift at a run is not looked at from the side. Its source
  `CubesAndPortals-addons/lizard/meshy/lizard.glb` (16.6 MB) is not in the repository.
  Since 2026-11-12 it says `rooms = all`, and every room of a server started
  from the title screen has it, not only the sandbox and the pocket halls;
  each server is told its own number for it (4 on one with only it, 5 with
  another add-on before it, the robot where it is missing), checked against
  two servers with --addon-species. A client that cannot read an add-on's
  body or arms counts one species fewer than the server and draws the next
  add-on's players one off.
- Guns in first person on every species (2026-11-14): in the front and the assault the species'
  arms -- human, mole, frog, and the add-ons fox and lizard -- play the world's arms' clips made
  again for hands (`robot_arms_hands`, tools/make_front_hands.py: hand and forearm one stiff
  piece turned from the gun, nothing turning at the wrist) and the guns are drawn out of that
  file (draw_arms; docs/MODDING.md). Seen in a client in the assault alone, stills of every
  species with rifle, pistol, lmg, sniper and launcher at rest, aimed, firing and reloading and
  the grenade at rest and thrown. Not seen: a clip in motion, the knight, a seat in a machine,
  the front with a gun in hand (only its lobby), yafps and the lab since the file was made
  small enough to be served. Known: the left hand is a fist under the gun, not fingers round
  it; the shoulders are wherever the hands leave them, so an upper arm may come into the view
  in a wide swing (a reload, the throw). The file is 938 KB of the 1 MiB a server hands out:
  a gun or a clip more in tools/make_front_models.py may take it over, and the tool then
  stops.
- Fox man (2026-12-13, an add-on in `CubesAndPortals-addons/fox`, not in the game): made again in
  cubes of 2 cm after the picture Meshy's first one came from. Seen in Blender on the robot's 79 clips.
- What the fox and the lizard wear (2026-12-13, their make_wear.py) is in cubes and their own,
  seen in the sandbox and the arpg, and both seen driving a kart. A client from before that date draws them in the robot's
  pieces in the arpg.
- Dragon knight (switched off): no styles, gear not refitted, the cape passes
  through the legs.
- Arpg: weapons are the robot's on every species; nothing shows a ring.
- Arpg, 2026-11-22 (icons, quests, buy back, materials, the Butcher, the Keeper
  and the crypt's exit room; seen by script under Xephyr, not played by hand):
  the eight materials only feed quests until crafting, enchanting and upgrading
  exist; held gear is from Meshy (tools/make_arpg_gear_meshy.py), textured, so unique
  and set no longer tint its trim (what is worn is in cubes since 2026-12-13 and does:
  tools/make_arpg_gear_cubes.py); the Butcher's and the Keeper's struck box is
  their T-pose's (half-width 1.8 and 1.0), wide to hit; the Butcher's numbers
  (hp 70, blow 10, 4.4 speed, level 3) are guesses. Meshy: 253 credits used (599 to 346).

## Limits, kept until somebody reports them

- Far out (2026-12-07): every place is a double (bodies, creatures, Jolt,
  the wire at protocol 135, a mod's coordinates), the GPU draws round a render
  origin and Mat4 carries its translation exact. Checked at 1000000: edges
  sharp, walking and crossings both ways with 0 refusals. A shaped block's
  boxes (NodeBox) are doubles too, and a crate cut by an opening is cut round
  a point of the plane (PortalCut::here_at/there_at). Float by design: the GPU,
  and Jolt's shapes, built relative to their body. The kart-loop check runs at 5 m/s: from 6.5 to 7 m/s the slow kart's roll is
  chaotic (17 to 158 degrees in floats, 153 at 7 in doubles).
  At 8.7e7 (2026-12-07): frusta built round the eye (ViewProj), 74 to 119 chunks
  drawn while turning, never 0 (was 0 / 153); clouds periodic; dig and place
  accepted (block caps 2^30, wire caps 1e9). A path search's key packs 21
  bits an axis: it repeats every 2^21 nodes, and one search's cells are at
  most max_nodes steps apart, so it is right at any distance. The dead came
  back at 0.5 20 0.5 inside a hill in a world with no plaza: a buried spawn
  now climbs its column to the surface (0.5 31 0.5 on seed 7). core:died's
  x y z were floats (8 nodes off at 8.7e7): doubles now.
  Float audit (2026-12-07): -Wfloat-conversion and -Wconversion (int to
  float) over every source, and a grep of explicit (float) casts on x/z.
  Fixed: the server's 21-bit cell keys (mod_changed, owed, watch_cells) and
  the client's ghost key, now Cell; StoredPlayer, bed, Death::at, Chute,
  Ledge::face, view_cut, funnels, 3D text, ghost faces, seat, unstick ring,
  belts, path corners, craft wedges, sphere fills, mob_hurt and ~130 casts of
  mod or block coordinates. Seen at 1.2e7/-8.7e7: a mod's site appears where
  it is placed, a saved place comes back exact (.25/.75). Float by design
  still: offsets in a frame (seats, MobRide, node boxes), directions,
  velocities, y.

- OPEN-35 (2026-12-07): a stage changed between runs leaves a seam with the old
  columns; a listening server spends ~20 ms a tick on columns; the welcome's
  hash covers the generated region only. `core.get_block` answers nil on a
  column not in memory since 2026-12-07 (all mods gone through; node_solid(nil)
  true); a stray write far above the world would make the sky over other
  columns read nil (the layer range only grows).

- Species bodies carry no clips since 2026-12-13 (the client plays the robot's on them); the frog's .bin
  is the biggest, about 960 KB of the 1 MB a server serves: the export asserts.

- OPEN-45: above about 120 m/s a body outruns the streamed ground.
- OPEN-46: a claim whose path turns back on an axis is refused.
- OPEN-47: the kart's server copy is bit for bit on one build only; no modified
  client was run against it.
- OPEN-29: a model block is not cut at a portal (bodies with models are, since
  2026-12-19, and so is a mod entity: kModelFS); a body through a mouth onto
  another world is cut here but not drawn there. A fifth opening in sight is
  not drawn. Floor to floor is a somersault.
- OPEN-37: single-pixel pinholes at one exact pose.
- OPEN-20: visible mod entities collide with nothing.
- OPEN-42: one Lua call per ABM cell, no batching.
- OPEN-43: one material per block and per tool.
- OPEN-49: a client-only mod cannot talk to the server; world code loads once a
  session.
- OPEN-54: meshing twice as slow with the new light; one shadow map, no
  cascades; box bodies cast none; 256 casters at most.
- OPEN-55: 16 dyes, not free colours.
- Still block models (no skin, no clip) are drawn 60 to a call (2026-11-29: a
  forest by the plaza had 9166 in sight, one call each, 18.6 ms a frame on the
  CPU: 50 fps, now about 600 on the RX 5700). Plants (not solid) cast no shadow
  any more.
- An opening's view costs about 0.45 ms of CPU however small it is (the walk
  0.11, models 0.15, bodies 0.07). From the plaza's worst corner, 9 views
  (gates, and openings seen through openings at 84 m, 42 x 32 px): 169 fps,
  210 after 2026-11-29 (water box per camera, models placed once per chunk and
  cut per cell by the view, one setup per view), 230 with an opening seen
  through another drawn flat under 64 px. Tried and dropped: a shorter range
  for small openings (291 fps at 64 nodes for all, but a floor window onto the
  pockets went all sky; kept to under 150 px it gained nothing). Left: a
  narrower walk (1 ms from that corner).
- A window once open streams until closed after 30 s unwanted; 70 MB of VRAM a
  window. Gates are 1 x 2: a kart does not fit.
- A far portal between servers is a mouth: 24 a room, not virtual.
- Parkour: nobody else sees a rope, a backflip or a kick; a forged hook untried.
- A crash loses up to 10 s. A world from before block names were kept is refused.
- Identity: the first key seen is trusted and nothing shows it.
- Difficulty only in the sandbox room; world rules not on the title menu.
- Worlds made before a change keep the old ground (paths, cities, waystones,
  chests, colour): `tools/track.sh --fresh`.
- Translations: text a mod builds from tables (lore, the diary) and the engine's
  refusals are not in the files; turret lines are English with a translation.

## Structure

- `games/assault/mods/assault_game` (5391 lines) is a copy of
  `games/front/mods/front_game` (3156): 2005 of the front's 2361 distinct lines
  are in both. Every fix to bots, machines or guns is made twice or missed once.
  Move what is shared into one library both load. Done 2026-11-19:
  `games/front/mods/front_game/battle.luau` (the guns, grenades, blasts, the
  bots' shared moves and every machine), and assault_game's `battle.luau` is a
  link to it; both `require("@self/battle")` and say what differs with a few
  values and hooks (`battle.server`, its `Game` type). front_game's init.luau
  is 1201 lines (was 3251), assault_game's 3426 (was 5438), battle.luau 2348.
  What stayed apart: a bot's mind (`think`, `step_bots`, where it goes), a bot
  at the wheel (`M.bot_drive`), the fleet (`M.start`), each game's rules, and
  the whole player's machine (its HUD, its drawing, what it hears): the client
  half is still two copies, a smaller job for later. The engine packed a linked
  file as `../../../front/...` and did not offer the mod to players
  (src/modpack/mod_package.cpp now keeps the name it has in the mod; mods_play
  fails on a world's code not offered), and `tools/typecheck.sh` follows a link
  as the engine does.
- `kMinProtocol` equals `kProtocol`: every alpha shuts out the one before. Fine
  now, with the launcher fetching the right build; to settle before a beta.
- `src/client/main.cpp` is 22139 lines and `src/server/main.cpp` 10236. Not a
  job for its own sake: when a part is next worked on (the timed client's
  script flags first), it moves out.
- 151 TODO/FIXME lines and 52 `ponytail:` notes in the code are not in this
  file: harvest once, keep what still holds.

## Portals, rooms and zones (plan of 2026-11-11, Giacomo's decisions in it)

Decided: a player makes and moves the portal of their own room (below); portals to other
worlds, and those worlds' rules, are an admin's. Rooms are made while the server
runs, when a portal to one is loaded, and let go when nothing leads to them. Bag
and health stay shared between rooms. A zone is a reusable piece of a level; a
player's zones are theirs alone until an admin approves them for everybody's
survival levels.

1. The frame's menu (`mods/portal`). Done 2026-11-11, by script only: owner,
   colour, scaling, window. Not seen in a client. Missing: a portal made or
   resized without a frame; who may CROSS a local portal (the engine seals
   mouths only, `core.portal_seal`).
2. Virtual mouths. Done 2026-11-12 for portals made while the server runs
   (`src/server/room_portals.*`, `schedule_mouths`): a portal between rooms
   holds a mouth only while a player is within 160 of either end, nearest
   first; the mouths to hand out are those past the world's own and the
   world's own a mod parked (`core.portal_park`: gates' second ways in on a
   plaza, pocket's mouths with no door). Server only, no protocol change.
   Seen in a client: through a frame of room b into room a's, on a lent mouth;
   the lender placed again and the portal moved to another mouth, the far end
   following. A survival sandbox's gates park every mouth and arch
   no site near a player wants (2026-11-19, `mods/gates`), so it has mouths
   to lend; seen by script: both mouths parked once at the start. Missing:
   portals to other servers still hold a mouth each (Limits); a player
   arriving in the half second a lent mouth changes hands comes out of
   whatever holds that index; a room that is a pair of openings and no mouth
   cannot have one.
3. A portal to another room from the frame's menu. Done 2026-11-12
   (`mods/portal`): "other rooms: yes" by whoever has the `portals`
   permission, then the other rooms' frames listed to link to; kept by each
   room's mod, a link made from the far room taken within two seconds. Seen in
   a client by script (the clicks sent as events, the crossing walked), the
   menu itself not looked at. Missing: only rooms that load `mods/portal` have
   frames (sandbox, inferno, pocket halls); such a frame is empty, with no
   membrane, while nobody is near; who may cross; tickets between rooms
   required and bound to the room (see Waiting for a decision).
4. Rooms from a file, started and stopped while the server runs. First part
   done 2026-11-12: `--rooms-file` (`[room NAME]` and its flags), a room started
   when a player nears a portal linked into it, joins it by name or by
   `/room start`, saved and stopped after a minute alone or by `/room stop`,
   `/room add|remove|list` writing the file; a stopped room started again from
   its world file. Seen with a client: the start from a portal, the crossing,
   the stop when left. Second part done 2026-11-12: a template (`[room
   home-*]`, a room made from it for any name that begins so, its world file
   and seed from its name); a room that is down gives its place up when all 64
   are taken (not tried: no run had 64); the personal room of each player
   (`mods/home`, "my room" in a frame's menu, `mods/portal`): the builder of a
   standing frame, 1 x 2, links it to the door of `home-<key>`, moves the way
   in by saying it of another frame; the title screen's worlds
   (`rooms.conf`, written by the client) and `tools/track.sh` have the
   template. Seen with a client by script (the click sent as an event): the
   room made, the walk through the frame out of the room's door, the stop
   when left, the start again by name, a name with no world refused; the
   title screen's world starting with its file. Seen with a client under
   Xephyr 2026-11-13 (/tmp/cnp_home): the frame's menu with "my room", the
   room started from it, the walk in, out of the room's door, back in through
   the door and out of the frame; the menu kept saying "it opens in a moment"
   once open (fixed). A level of zones laid in a client's world, seen only in
   part (the test's camera cannot look down). Missing: the client's title screen and
   `tools/track.sh` still write their own list of the rooms they start with;
   new rules (PvP, who may build, flight, a fixed
   hour); one page for all the rooms (each room's World page is its own:
   an admin stands in a room to set it). Since 2026-11-12 rules are
   declared by the mod that reads them (`rules:declare`: hunger, weather,
   grave) and every themed world loads `mods/rules` (a link in its mods),
   so `/difficulty`, `/rule` and the World page are in each room, kept in
   that room's `<file>.difficulty` and `.rules`: seen by script (the twelve
   rooms load it, the list of rules on a server), no page looked at, and
   which themed worlds' creatures heed the difficulty not gone through. Of
   the personal room:
   its door stands where the world put it, 3 north of the spawn, on a plaza
   in a world that has one (the player moves the other end only); a frame
   broken while its builder is inside: `/myroom leave` (2026-11-14), out to the
   first room's spawn (core.room_send, protocol 125); who may cross and look:
   `/myroom` whitelist or blacklist and look yes|no (core.room_access), held at
   every frame leading there and by the room, seen with two clients
   (/tmp/cnp_home: red membrane, look without going in, let in once removed
   from the list, the way out after the frame was broken); frames of one
   player in two rooms both wish for the door and the first has it; gates,
   keys and pocket load there as in the sandbox and lead nowhere; the
   template's mods are those of the client's last start.
5. The zone (`mods/zones`). Done 2026-11-11, by script only, in no client: a box
   saved with its doorways (`zones:doorway` in a side) and markers, turned and
   mirrored with every block's facing; a level laid from a seed, an "end" zone
   last; `zones:lay` / `zones:mark` / `zones:laid`; a player's zones private
   until `/zone approve`. 196608 cells saved and read back in one call, so
   OPEN-42 does not bite at 64 x 48 x 64. Missing: a level laid by a mapgen
   stage for a survival slot (it is written at run time, 4000 cells a tick);
   zones shipped with the game: none yet, the way is there since 2026-11-13
   (`tools/zones_ship.py` writes `mods/zones/shipped.luau` out of a world
   file; seen by script: a zone made by hand in a store, shipped, laid on a
   server that never saved it); doorway kinds other than "door"; levels on more
   than one floor are only what the zones' own doorway heights give.
6. The workshop room: an editor in the game, a "try" button, an admin's approval.
   Decided 2026-11-19: one per player, a template `workshop-*` like `home-*`
   (flat, flying, blocks without end, no survival rules), entered from the
   frame's menu ("my workshop") or `/workshop`, left with `/workshop leave`; a
   wand picks the box by two corners, a panel sets name, world, role, d, weight,
   mirror with Save, Try, Propose; Try is anybody's in their own workshop (a
   level of their private zones and the approved ones laid beside, the player
   put at its start, Back to where they were), elsewhere still an admin's; a
   zone proposed is a status between private and approved, the admins told
   (mod_notice) and given a list with try, approve, refuse; saved over, it is
   private again.
   Done 2026-11-19 (`mods/workshop`, `mods/zones`), seen by script only, in no
   client: /workshop from the sandbox started workshop-KEY and sent the player
   (core.room_send now starts a room of the file); in it the flat floor, no
   hunger, no weather, peaceful; the wand's two corners, Save (save and the
   three sets), Try (a level on the trying ground, the player at its start
   marker), Back, a second Try after the first was taken away; a block dug gave
   nothing (driven by a scratch mod emitting core:used and core:ui_click: the
   probe has no panel). The admin told on coming in, show, refuse, the maker
   told. Not seen: the panel and the drawn box on a screen; a block put down
   coming back (the probe places nothing). Then, the same day: "my workshop"
   (or "leave the workshop") in every frame's menu, through "workshop:go" (seen
   by script: the click from the sandbox started the room and sent the player);
   the workshops' template says `no-plaza` (a new flag: core.plaza() nil, so the
   mods set no tables, boxes or benches on the floor -- seen: 16 blocks round
   the spawn without it, none with it); the owner refused by name was the
   session's name read after the room's rule asked (the name is --owner's),
   now set before it -- seen: --owner bruno let into anna's workshop, and told
   it is somebody else's. Missing: a list's "show" lays beside the admin
   wherever they stand.
   6b. Tools made for each kind of world. Chambers decided and done
   2026-11-19 (with 7's chambers): the workshop loads the worlds' block mods
   (games/workshop/mods, links; chambers_core leaves its world's rules out in
   a workshop) and a brush puts down a palette's blocks, the bag untouched;
   joined by rule, not by hand: each button, push button, target tile and
   turret (marker "mob") holds the nearest door, a door nothing holds opens
   as somebody comes near (chambers_game, "levels of zones"; zones:watch /
   zones:block say where the blocks went). Seen by script (a zone built by a
   scratch mod, saved, approved, laid by /zone try, a site's keys:level and
   the series): the door held by a body on the button and shut again, the
   exit done, a site's way out built, the pit back to the start, a level laid
   again over its last without what it held twice; a plate's throw worked
   out towards the target (not flown: the probe does not move). Not seen:
   the brush and the palette in a client, a turret of a zone, a push
   button's clock, the vent's cube in a level, the more button pressed by
   hand (its call made from a scratch command). Left: the dissolving field
   and the fixed portals in zones; Try in the workshop lays the geometry
   only (chambers_game is not loaded there); no chambers zones shipped yet.
   Arpg done 2026-11-19 (with 7's arpg): its blocks in the workshop
   (arpg_core leaves its world's rules out there), and a site's lands of the
   approved arpg zones when there are any (else L.add_level as before): one
   area at the site's level, a pack at each "mob", the lord and four at
   "exit" (down: keys:cleared and a portal to the start), a chest at "loot",
   a thing to break at "trigger"; a zone's floor is its lowest layer, laid at
   GROUND - 1 (everything in the arpg stands at GROUND). Seen by script: a
   zone saved, approved, a site's keys:level laid it, the player at its start,
   the chest, the pack, the lord and its four, the barrel. Not seen: the lord
   killed (the probe does not fight), the brush's arpg blocks in a client.
   Left: lands laid again after a restart over the last without clearing
   (the same seed and zones lay the same; others could leave walls); an
   admin's /zone try adds an area each time; corridors between zones are the
   zones' own doorways, no waypoint in zoned lands. Found on the way: a
   workshop with the sandbox's mods and the chambers' and the arpg's whole
   came to 1082 models, past the 1024 a welcome carries, and refused every
   client; a world's block mod now stops after its blocks in a workshop (888
   models there now). Each world added there has to keep to that.
   Backrooms done 2026-11-19 (with 7's): their blocks in the workshop (the
   backrooms mod returns after its blocks there), and a fresh site's level of
   the approved backrooms zones on Level 0 (backrooms_exit, kept as
   "zslot:N" in the plan's shape): in at "start", the way out four west, the
   radio to "exit". Seen by script: laid, the player at the start, the way
   out's hole, the exit found (keys:cleared). Not seen in a client; the
   lights are the zones' own blocks, no rule.
   Parkour done 2026-11-19 (with 7's): its blocks in the workshop (the mod
   returns after its blocks there), a fresh site's course of the approved
   parkour zones at LF ("zslot:N": start, summit, pads): pads nearest the
   start first, "exit" the summit. Seen by script: laid, three pads, a fall
   back to the last pad, the summit done. Not measured: whether a zone's
   jumps can be made (the builder tries them in the workshop, where the
   parkour moves are not on: parkour_core is not loaded there); the summit's
   doorway opens on the summit itself.
   Inferno done 2026-11-19 (with 7's): its blocks in the workshop (inferno
   and inferno_heart return after their blocks there), a fresh site's
   fortress of the approved inferno zones (inferno_heart, "zslot:N"):
   braziers and gate cells as laid, the guardian at "exit", "mob" a brute or
   a wraith within 16. Seen by script: laid, both braziers lit by a used
   event, the gate gone, a brute at the mob, the guardian risen in the hall.
   Not seen: the guardian killed, a client.
   Front and assault decided and done 2026-11-19 ("the two maps may be random
   zones"): zones:scatter (layout's L.scatter: rows of zones side by side over
   a field made flat, only when there are zones); the front's band between
   the yards laid again at the start and at every new round, its "key"
   markers the points; the assault's valleys before strongholds 1 to 3, either
   side of the road, as each is manned (the strongholds, the hall and the
   escape stay hand-made). Seen by script: the front's field of 35 zones at a
   start, three points of their keys; an assault valley laid (a zone's floor,
   the flat ground between, the road whole). Not seen: a round on it, bots on
   a field of zones, a client. The assault's valley is laid ahead and lost if
   its columns are made and let go before anybody gets there.
7. Each world onto zones: chambers (done 2026-11-19, 6b), arpg (done 2026-11-19, 6b), backrooms (done 2026-11-19, 6b), parkour (done 2026-11-19, 6b), Inferno (done 2026-11-19, 6b), the
   front and the assault (done 2026-11-19, scattered).

Tickets between rooms: decided and done 2026-11-19 (protocol 127). A room past
the server's first takes a body only with a ticket signed for it by name (the
room is under the signature, ticket_challenge; "" signs what it always did, and
the first room takes that too), with or without --require-ticket; joined
straight it is only looked into. The client now asks a ticket for a room of
its own server. Seen: the real client (Xephyr, --mouths 0) crossed a into b on
b's ticket and was given one back; the probe's new --room b refused, --room a
let in; a ticket signed for "a" refused at "b" (protocol_test). core.room_send's redirect followed by a real client: seen 2026-11-20 (a rig
mod in room a sending the player to b 5 s in; b's mod saw them at its spawn).
It aborted on arrival -- no window had built that world's renderer -- fixed.

Rooms starting while others run: fixed 2026-11-19. A room started from the
rooms file held the rooms' lock for its whole start; an inferno room stopped
the two rooms already up for 2.9 s. It now lets go after each mod it loads
(ModHost::set_between_mods), after each startup column its mods' stages
generate, and while it builds its media; the rooms the server starts with
still start one after another (the first's store is everybody's
core.shared_storage). Measured: the worst tick of the rooms already up
214-258 ms (one column's five stages), down from 2.9 s.

A player's own room is a room of the server with a world of its own, one a
player (not the pocket hall, which stays what it is): made the first time its
portal is loaded, let go when nobody can reach it. Built 2026-11-12 (4).

## Additions proposed (2026-11-09), none designed

The small and medium ones are built (2026-11-20/21, in 0.21.0-alpha.1): errands
on the map, bone meal and flesh, signs on their boards, a caret and Tab, stained
glass, loops in use, item odds and a ghost on the track, the first hour as a
guide, circuits' rest (walls and ceilings, bus gates, the chip bench), chambers
16 and 17 (light bridge, gels) and survival's own rows of chambers, cards as
items for the museum, karts that bump. Not done of them:
the chambers' funnel and angled panel in a chamber (see Mods, above).

Large, each wants questions first:
- Front PvP as a mode of its own (see decisions).
- Survival's new pieces for the arpg, the front and the assault (plan 5b).
- An online mod catalogue with signed packages (with OPEN-39).

## Distribution (M10)

- OPEN-40: macOS never run (script and CI job written; the client needs Apple's
  SDK; the launcher cannot install a .dmg). Windows only under wine: the menu's
  clicks untried, no stack dump or watchdog. Back-to-title keeps the identity
  (a CRT pipe through `_execv`) and curl/tar run with no console window
  (`run_shell`, CREATE_NO_WINDOW): both seen under wine only, 2026-12-07.
- Unsigned everywhere; macOS for good (no Apple developer account). App id `io.github.giacomo986.CubesAndPortals` since
  2026-12-07 (was a placeholder under giacomoperin).
- Not seen: the publish job signing a real tag; the launcher's install from
  real GitHub and its install-first and refusal paths; the flatpak installed.
- OPEN-39: a `.cnpmod` is checked against its own hash only: no index, no
  signatures, no trust decision.
- OPEN-52: Android (docs/ANDROID.md): an arm64 APK, API 26+, from
  `tools/dist/package-android.sh`, released with 0.22.0-alpha.1 (2026-12-08,
  uploaded to the release by hand, debug key). It runs on a Redmi with a Mali-G615
  (2026-12-08): the title, a world with all 13 rooms, the touch controls, the
  on-screen keyboard and chat, immersive mode, back to the title, leaving and
  coming back. First run measures its graphics: on the Redmi, without clouds,
  tier 1 (half resolution) took 22.8 ms a frame, tier 0 18.1 ms, and it settled
  on tier 0; clouds alone had been ~45% of a frame, portals are the largest part
  left. The APK is 55 MB (each content once, copied out on the phone; it was
  165). A fire button for the left button. No browser build. Left: a release
  key, other phones. Mod HUD text grows with the interface (`core.hud.zoom`)
  and the title keeps the name's band (2026-12-08, after 0.22.0-alpha.1).
- Before any release: `ALL_OPEN` and `FRONT_OPEN` false in `mods/keys` (both
  false today), a new `kEngineVersion`, CHANGELOG in the three languages, a tag.
