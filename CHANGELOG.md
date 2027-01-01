# Changes

*[Leggi in italiano](CHANGELOG.it.md) · [Leia em português](CHANGELOG.pt.md)*

One entry for every alpha handed out, the newest at the top. How they are numbered and how an
alpha is made: [docs/BUILDING.md](docs/BUILDING.md#versions).

## 0.26.0-alpha.1 — 2027-01-01

In short:

- **The story can be played to its end**: the engineer's laboratory made again from scratch, the battle of the seven
  parallel worlds, the wedding, and a house that is not made of cubes.
- **The Shoal**, a sea of fog to sail to with the Morsalto and Vela, and a lighthouse that hunts by ear.
- **Pepe and Bruno in every world of the story.**
- **Walking on walls and ceilings**, with gravity panels and boots.
- **Falls hurt again**, unless you wear cushioned boots.
- **Update client and server, and the add-ons with them.** A 0.25 still joins a 0.26 and the other way round, but without what is
  new: no walking on walls, and no way into a world with very many add-ons. Saved worlds open as they are; only the land of the laboratory and of the wasteland is made again, bag and missions kept (the old file stays beside
  it, `.old`).
- **The game has grown with its worlds**: the downloads are twice as large, and on Android it takes about 1.5 GB.

One by one:

- The protocol is 142 (it was 139). Update both client and server: each does its own half of the points about gravity, about the sword and about the files.
- **Walking on walls and ceilings.** Two new things. The **gravity panel**, a block that glows: walk into one on a wall and you go on up
  it, then across the ceiling, for as long as there are panels under your feet; off them you fall as always. The **gravity boots**, worn
  on the feet: with an empty hand, a right click on a wall or a ceiling, even a distant one, makes it your floor; another click and you
  are back. The others see you walk up there. Asked for by the community, and mods can do it too (`core.body_gravity`).
- **Falls hurt again.** For a while landing on flat ground had cost nothing, from any height. Now it is a point of health for every
  block past the third, counted when you touch the ground. Free as before: water, ladders, slides, ropes, gliders, and hands that catch a
  ledge. Free too: coming down from where something threw you, stepping through a portal to a lower place, driving, and being moved by
  the game. Weaker gravity, a softer landing.
- **Cushioned boots.** Worn on the feet, no fall costs anything. Iron boots, two feathers and two balls of wool. In the worlds made of
  jumps (test chambers, parkour, platformer, arena, laboratory, track, sky islands) you arrive with them on. And
  `/rule fall_damage off` turns falls off for a whole world, where a world has the boots.
- **The gravity panel shows which way is up.** Its face that is up is gold, and it is your own up: two players standing on two walls see
  the gold on two different faces of the same panel. Mods can do it too (`core.node_up_face`).
- **Test chambers: number 19, "the wall is a floor".** Gravity panels and portals together, to cross a pit. In worlds already begun too.
- **The sword strikes with one hand.** In first person the blow is a cut from the upper right to the lower left, with the left arm
  still: before, both arms flew up in front of the eyes. A quick click shows the whole blow, to whoever strikes and to whoever
  watches. Struck walking, jumping or crouched, the legs go on walking instead of sliding along in the blow's stance. Any weapon a mod
  adds is swung like this, whatever its name. Asked for by the community, for a mod of light swords.
- **Whoever stops, stops.** Seen from outside, a player went on walking on the spot, or stayed in the jump's pose, for half a second.
- **Pumpkin, watermelon and its slice have pictures of their own.** In the slots the first two were a square of orange stripes and one
  of green ones, and the slice was tiny. The blocks put down are as before.
- **Hands no longer pass through the body.** When a character goes from one gesture to another (the pick raised, the bow drawn, a
  slide) the arm took the shortest way, often through the belly. Now the hand goes round the body. It holds for every character, those
  of mods too.
- **The villagers are no longer switched off.** In a world with many shops the game could switch them all off ("villagers switched
  off" in the chat), because they looked for room for too many buildings at the same moment. Now they look for one at a time, without
  stutters.
- **A world can have twice the files.** The sandbox with many add-ons reached the limit of 8192 models, textures and sounds, and what
  was left out was the mods' code on the player's machine: no wedding, no door to the house. Now it is 16384.
- **`/evento`: the new events, live.** For admins: it opens a list with a button for every meeting with Pepe and Bruno, for the ending
  and for the allies' moves; with a name (`/evento inferno`, `/evento piega 2`) it goes straight there, from any world, and the event
  begins by itself. In the Threshold, for the first minute, no blow brings down whoever is watching.
- **Pepe and Bruno in every world of the story, with a number that always grows.** Twelve new meetings: Inferno, Backrooms, the
  wasteland, the valley of the two armies, the arena, parkour, the sky islands, the moor, the graveyard, the track, the test chambers
  and the Shoal. Some can be seen from the road, others must be looked for. The bomb's number counts the meetings you have had, in
  whatever order; the laboratory and the crypt count too. `/prove` and the diary say which you have seen and how many are missing. The
  Backrooms suburb's houses with their light on can be told from the street: their windows are lit.
- **Parkour: the ropes that save Pepe and Bruno can be seen.** The shot hooks two ropes over a crane's arm, at the edge of the
  first rope's landing: each of the two grabs his with both hands, swings on it and lets go over the pad. The crane appears in
  worlds already begun too.
- **Graveyard: the dead who go back to sleep dig their own graves again.** One after the other they kneel, dig with their hands, lie
  down in the hole and pull the earth over themselves. While Pepe and Bruno talk, the camera keeps both of them in the picture.
- **Track: the kart with the bomb goes the right way about.** It leaves the bay nose first, turns its front wheels before it bends and
  follows the line those wheels give it. It still goes against the traffic: that is Pepe's idea.
- **Test chambers: the window over chamber 06 is a single block.** A portal goes through it, a player does not. It shrinks in worlds
  already begun too.
- **Whoever walks away from a talk has their clicks back.** A few steps from who was speaking, the line stayed open and the left button
  did nothing any more: no blue portal. Now the box closes, and the talk goes on when they come back. With more
  players, it goes on with whoever stayed.
- **The Shoal: the lighthouse can be escaped.** Its beam locked on at the first touch and turned faster than the ship: whoever was not
  behind a wreck already sank in fifteen seconds. Now it only goes after those who stay in it, turns slower, and after a bite loses
  the ship for a while; the red rings can be steered out of. A blue ring marks the nearest shelter, to fire at the chains from.
- **The Shoal: the boarding and the dark can be read too.** On foot, a blue ring marks the next cover and a line warns when the light is
  coming; whoever falls starts again beside the old ship, not on her deck, which had no way out; on the planks of the lighthouse a
  shake makes one stumble, not do the whole climb again. In the dark the screen says when to have Vela scream, when to fire and when to
  get out of the way, and a charge bites once only, a little less hard.
- **The Shoal: the lighthouse searches, it does not know where you are.** It turns about among the wrecks by itself, and comes round when
  it hears: full sails, guns, dashes. The louder, the quicker it comes. At the third noise from one place, it bites there. A "Noise"
  bar and a line say what it has understood: "It doesn't know where you are", "It has heard something", "It sees you!".
  A bite silences the guns for five seconds: running about and firing does not pay.
- **The Shoal: the boarding is yours to do.** With the chains broken the monster is dazed: come slowly alongside its tail, inside the
  blue ring, and throw the grapples with the left button. The camera shows its back and the lighthouse to reach, and the goal is
  always at the top, with the metres left.
- **The Morsalto dashes.** In battle, **Space**: sideways with A or D, back with S, ahead otherwise. Better engines ready it sooner.
- **The Lantern strikes even as it sinks.** Hit in the heart, it brings its tail down on the ship: out of the red ring. Then it is lost in
  the mist and comes back from another side, with false shadows of itself that Vela's scream melts.
- **Ship and monster, sharper.** The Lantern is made anew out of pieces of real ships, and both have boards, nails and grain that stay
  crisp from near. For mods: a model can ask for pixel textures (`docs/MODDING.md`).
- **Smooth edges.** A new button at the bottom of the Video panel, on by default on computers and off on Android; it takes effect at the
  next start.
- **One really sails to the Shoal, and with Vela.** Nina does not leave unless you are aboard. The Morsalto rises, Vela screams, the sky
  tears open and the ship sails in; between one world and the next there is a stretch of dark with sparks rushing by; then a second
  breach, and the ship comes out into the mist. Whoever stays on the ground sees her go. A click skips the arrival.
- **The Morsalto comes to fetch you.** `/morsalto` tears the sky open: she comes out of the breach, alongside whoever called her, and she throws a rope, in the open or down
  through leaves: right click to climb it, and again to climb down. More than one can.
- **The Morsalto's statuette works at the sky too.** It answered only to a right click on a block nearby, and in the air nothing
  happened. At the end of the meeting with Vela a notice now says how to use it. Where there is no sky, as in the Backrooms, a notice
  says the ship comes only in the open: before, she stayed stuck in the ceiling.
- **The Morsalto moors.** At the wheel, **F**: she comes down to the ground under her, stops and throws her rope; **F** again and she is
  off. While she is moored the wheel does not move her. `/morsalto attracca` and `/morsalto disattracca` do it too.
- **The Morsalto has one helm, at the stern.** Her wheel is always on the poop, over the cabin: in the sandbox, on the voyage and in the
  Shoal. Two stairs, one each side of the door, join deck and poop; one walks up them, while she flies and turns too. At every level of
  her parts the helmsman's place and the stairs are clear. Her jibs are tied to their stays, with their sheets led aboard.
- **Coming down while standing on a ship is no longer a fall.** After a descent of more than twenty blocks, if only to moor, the first
  step up killed. Jumping onto her deck from a height hurts as before.
- For mod makers: `core.craft.mount` mounts a vehicle on another too. It stays solid and follows its carrier without straying.
- **Pepe says who he is only once.** It used to take a meeting seen to the end: whoever left halfway heard "Io sono Pepe, detto
  Miccia" again in the next world, and in the sandbox he always said it. Now hearing it once is enough, in any world.
- **Bruno takes shelter and coughs properly.** When he crouches his hands stay on his head, and he peeks; when he coughs the fist
  follows his mouth instead of going through his neck. `/evento valle` starts even with a shell crater in front.
- **An ending for whoever finds them all.** After the last battle and the wedding, Pepe and Bruno come to the sandbox with test number
  one hundred. What comes out of it stays there, hanging over the grass. After that they turn up now and then, and the number goes on.
- **A house that is not made of cubes.** At the end of that ending Bruno gives you his device. Held, a right click opens a door onto a
  hyperrealistic sitting room, with the window's real light in it; a lever by the door brings the evening. In the engine: a model can
  bring its own light, worked out beforehand, in two states to fade between (`docs/MODDING.md`), and a model's textures can be JPEGs.
- **The house has one thing for every world**: the lit stove, the chainsaw leaning on the firewood, the chess game of red against blue,
  the ship, the crystal with its crossbow and the rest. None is explained: the list is in `games/casa/README.md`. In the evening the
  stove lights the sofa's corner.
- **The house has a real door.** From the grass it is a door like any other, with a frame, a leaf and a handle: it comes shut, stops
  whoever walks into it, and turns on its hinges only when the room is all loaded. Before, one saw the green whirl, black, and the
  blocks that hold the room up. The walls of the passage, which from the grass went towards the room and from the room towards the
  grass, are gone. For mods: portals between rooms can be flat (`core.room_portal_set`, last argument) and `core.portal_ready` says
  when the world on the other side is ready to be looked at.
- **The house's door stays open behind whoever goes through it.** Coming back to the grass it was shut again and opened once more, and
  going in for the first time one saw the green whirl for a moment. It now opens wide, back beside its frame.
- **The game no longer jams while a world's models are read.** Behind the house's door it went down to 4 frames a second, single frames of
  up to 240 ms. The reading and the decoding of the pictures are now done on a thread of their own, which gives way to the game, and the
  card is sent a little each frame: the longest frame is about 16 ms, and the door opens no later than before. It holds for every world.
- **A mirror shows what is beyond the portals.** In the house's mirror the doorway had no grass in it. It shows two openings at most;
  any others look shut.
- **A mirror works seen through a portal too.** From the grass, the one in the house was a plain grey sheet. And one that is off the
  screen is no longer drawn.
- **The house's door works when it is put down a second time.** Moved elsewhere, at times it never opened, and
  in the house there was no longer a door to come out by. It held for any portal between rooms closed and set again under its own name.
- **Pepe and Bruno act out what they do.** Bombs are thrown with one arm, looking at the target: it used to be the tug-of-war gesture,
  turned to whoever was listening. They kneel at the fuse, hold out the bracelet, light the cake, look at the device while it warms up,
  and get up from the ground instead of being on their feet at once. They run when they leave, and go into the rift one at a time. In
  every meeting, the laboratory, the crypt and the wedding. Eight new clips, `bom_*`, from `tools/make_famiglia_clips.py`.
- **Walking by many portals no longer switches a mod off.** Thirty seconds after losing sight of a room the game closed it without
  telling anyone, and one of its drawings could be handed to another room's mod: in the arena Pepe and Bruno were mute and in the dark.
- **A creature turns, it does not snap.** It used to go from one way to the other in a single frame; half a turn now takes a third of a
  second.
  So do the guests at the wedding, where Vela and Dado no longer dance inside a chair.
- **In the arpg, whoever turns up after you broke a barrel no longer takes its place.** Pepe could have the target's gold rim and the
  "BARREL" bar at the top of the screen.
- **Whoever steps down off a block no longer clings to the wall for an instant**, and a creature walking over a chest no longer goes back
  and forth on the spot.
- **A portal between rooms keeps its place for three seconds after the last player near it has gone.** Going through one, both rooms
  took all their portals away and put them back.
- **A mod that is in two worlds, seen through a portal, draws the right models.** It took the numbers of the world one stands in.
- **The server stops without falling.** With several worlds up, stopping it could bring it down halfway, and the worlds not yet
  closed lost what had changed since the last save: they used the shared store (`core.shared_storage_*`) of the first, already gone.
- **A flat door is no longer entered from behind.** Whoever leaned on its back came out on the other side.
- **A door that has been taken away no longer leaves a hole.** A temporary portal to another world, once shut, could go on being drawn
  where it had stood.
- **Cemetery: only that world's own arms fight.** The shovel, La Promessa and the scythe do combos and damage, the glove strikes
  as before. With anything else in the hand no blow and no light comes of it, and the bow is not drawn: a notice says so.
  For mods: `archery:pre_draw`, which can be cancelled.
- **The engineer's laboratory is made again from scratch.** Five places: the entrance with its seven locks, the workshop with
  seven trials, the study with the tape, the machine room and the north gallery. In the workshop you mend **Dado**, the old
  assistant robot, who then fights beside the players: he can be taken apart, and is put back on his feet by bringing him his
  head and holding the right button for three seconds. **L'Ospite** has four parts (the cage, the collapse, the dark, the
  machine) and only its golden core can be hurt; whoever falls starts again from the part they were in. Then a kart escape on
  a road that comes down. With the keys of the cemetery, the wasteland and the lighthouse you go back for the last act. In a
  saved game the laboratory's land is made again, keeping bag and missions.
- **`core.render.blocks`**: a mod draws a body of up to 28 x 28 x 28 blocks, with the world's textures and light, any size and
  turned as it likes; built off the frame thread. `tools/soglia.sh` shows what it is for: a black world with the last enemy's
  four-dimensional body, `/entita 1` to `6`.
- **The battle of the seven parallel worlds** (`games/soglia`). From the Threshold's ring seven portals lead to
  as many worlds, each with a slice of the last enemy and a notch. With the notch gone the world closes: its blow goes on
  to the others, which get harder, and whoever fought there comes to help. Whoever has nothing to shoot with strikes
  its echo, a small copy that walks the arena, with any weapon, or throws the fragments it leaves. `/battaglia` (admin). Several bodies of
  `core.render.blocks` with ids next to each other are now all drawn: before, each pair became one.
- **The battle's Crypt** (`/battaglia 2`). Pepe and Bruno are
  there, the black powder that falls from the seams is carried to the cauldron and becomes the bomb that opens the shell, in three
  acts: the ruins, the rising lava, the hanging test chambers where Bruno goes in and lights it. `/battaglia 2 3` starts at the third.
  With the core bare, three more lumps make Pepe's big bomb: Bruno drops it between two doors, faster and faster, while they argue about who
  lights the fuse, and the last door opens into the core.
- **The battle's laboratory** (`/battaglia 5`). The room turns with the cage, a quarter at a time, and a wall becomes the floor:
  every side has a brake to pull. Then Dado holds the cage still and a plate throws one inside, before the core.
  Or throw Dado in (right button): he is a die, he bounces from wall to wall, and every time the room is turned under him he falls on the core bigger. He is loaded. For mods:
  `core.view_roll(degrees, true)` tips the view from the eye.
- **The battle's valley** (`/battaglia 6`). Reds and blues together against the legion and the hand, which comes down as a fist
  of blocks: have it land on the charges, carry the reds' shells to the blues' tank, climb its knuckles while Basoalth holds it.
  With the core bare, the truce: keep your eyes on three marks, reds and blues fire together, and Basoalth throws a piece of his mountain at the core with the soldiers on it.
- **The Secca's battle** (`/battaglia 1`). On the mended Morsalto, with Vela at the bow: four lighthouses that throw rays over
  the sea, brought down with broadsides; enemy ships that fight, to sink, ram or tow with the harpoon; then bow first through the gap her scream holds still.
  With the core bare, keep the bow on it: Vela fills her lungs, screams the sea open, and the ships it sank come up all round it, fire together, and ram it.
- **The battle's islands** (`/battaglia 7`). In the air, on wings and currents: lightning rods on islands that then come down,
  charged clouds on the Manta's back, a dive on the crack in the palm. With the core bare, the eye of the cyclone: six charged clouds in
  a ring, the pack comes, the wind hurls the fallen islands, and it ends in a dive with the lightning on you.
- **The battle's graveyard and wasteland** (`/battaglia 3`, `/battaglia 4`): two sides of one wall. In the graveyard, in third person, a
  combo throws pieces of it up to Lisandra, who reaps them; in the wasteland it runs round a ring road, and from a buggy its plates are
  torn off with the harpoon, with Tobia's copies thrown into its gears. A good blow on one side opens a weak spot on the other.
  Lisandra fights on her own as well, among crypts, chapels and tombs; and when the core is bare, kept safe while she concentrates, she calls the dead: forty get up out of their graves and throw themselves at it. In the wasteland the wall's bombs are struck back (right button, as the
  circle closes) and wrecks are harpooned and thrown at it. When the core is bare, Tobia himself can be harpooned and thrown in: he multiplies, does a great deal of damage, and goes back to his truck.
- **The end, and the wedding.** From the laboratory's lever one goes on to the last battle, in an ordinary game. The souls put right in the
  graveyard and in the wasteland are counted together (`mods/pact`): Death, on the ring, says how many are missing, and in the end they decide
  what becomes of the bride and groom; 21 of the 31 there are today are enough. The Morsalto in the battle is the one the player has
  bettered, and the end makes her as good as new. After the credits, a wedding in the sandbox (`mods/wedding`, `/nozze`): the couple's
  waltz, guests who dance and, once he is beaten or forgiven, Tarantolone the ogre.
- **The splinters of the other worlds** (`games/soglia`, `/battaglia scheggia 1`-`8`): between an act of the battle and the next the cut slips,
  and for half a minute one plays in a piece of another world, with its camera and its rules: parkour, karts, shooter, platformer, arena, tower
  defense, moor, backrooms. Winning one slows the enemy down. For mods: `core.body_parkour`, parkour for a single player.
- **The tallest, and the end** (`games/soglia`): the last notch is fought on the ring, against the taller copy of the engineer, who has the weapons
  and the looks of whoever fights him: each player sees themselves. His guard broken, the fight falls into one of the closed worlds, and whoever fought there takes a tool from him. With his hands empty it is the player's turn: whenever he is stunned, they fold a side of the ring round him with their gaze, and every fold takes one of his dimensions. Out of spite he calls in other enemies, the allies come in too, and so on till it all closes to a point. Then the veil, the lever, and the bride and groom. `/battaglia 9`.
- **The belly** (`games/soglia`): with the seven worlds shut the threshold swallows whoever is on it. Five rooms in the dark, where one follows
  Vela's scream and not the voices, and what the taller copy of the engineer remembers. `/battaglia 8`.
- **In the battle's graveyard only weapons and tools strike**, those of mods included. For mods: `core.item_counts_as` says an item is a
  weapon or a tool when its numbers do not; what wears out with use (a hoe, shears) now counts as a tool.
- **For mods: `core.render.player` and `core.render.as_player`** draw the player, with their species, colours and clothes, in a scene or in a
  creature's place, drawn out too.
- **The jacket found on the old ship** is now a scientist's lab coat, burnt along the hem.
- **`core.view_free(on, lift, rest)`**: where the camera round a body that drives goes back to, in degrees from straight behind: what one
  drives round stays in the picture.
- **Riding something with wings**: `core.body_glide` and `core.body_balloon` together, and one flies where one looks, up too.
- **The Shoal, the Lantern's sea of fog** (`secca`). With the add-on `morsalto`: call the ship, go aboard and talk to Nina, at
  the bow; whoever is on deck goes. There Vela faces the sentinel that took her family, in three parts: the light, the
  boarding, the dark. The ending gives the lighthouse lens, the key that was missing for the laboratory's last act; Vela takes
  home whoever asks her. `/secca 1`, `2`, `3`, `fine` or `capo` (admin) start from there.
- **The Morsalto in six parts**, three levels each: the ones bettered with Ferro aboard count in the sandbox and in battle.
- **Dado leads through the fight with l'Ospite.** In every part he tells each player one thing at a time, from what they
  hold and what they have already done; the mission bar keeps it written and a blue mark stands on the place meant. In
  pieces, he first explains how to mend him. He can be mended with the rope in hand, a blow no longer stops the hand, and
  for 12 seconds after it nothing touches him. The valves in the pit can now be shut.
- **A side mission in the laboratory: Dado's arm.** Once Dado is mended, talk to him with the right button: he is without his
  welder's arm. Three pieces, each got with one of the workshop's tools: the cell behind a net (portals), the sight on the
  back of the Sweeper, which runs away (frost), the barrel walled in in the study. It is put on by hand, tried on four
  Scarti, and from then on Dado shoots: at the Scarti, at the orbs that come at him, and at the Host's core when it is open.
- **Pepe and Bruno in the laboratory.** On the study's high shelf, reached with the rope, is a button with a sign saying not
  to press it. It disturbs the fourth dimension: the lights fail, the air tears, and Bruno's portal opens by itself right
  there, with the two of them in it and more surprised than whoever is watching. Pepe has bomb number sixty-two, Bruno says
  not here, but the fuse is lit already: Pepe throws it at the wall, and the barrel is inside. `/laboratorio arma` starts
  from the mission, `/laboratorio armato` has it done.
- **The laboratory's great door** is rusty iron, with teeth that bite into each other. At the seventh key it opens in jerks,
  sticks half way, trembles, then gives all at once with a bang. `/laboratorio portone` shows it again.
- **The torch casts a cone of light**: its beam is seen in the air, dust and all, and where it lands it really lights walls,
  things and creatures. For mods: `core.light_beam` and the `"cone"` effect.
- **The kart escape.** With l'Ospite beaten the alarm goes off: the laboratory is about to undergo a phase shift in the
  fourth dimension, and everybody has to leave. Outside, round the road, the sky opens on other universes: a planet cut in
  half with its layers showing, pieces of worlds adrift, and other karts racing the same road alongside and upside down.
  Whoever looks drives them, in their own kart and clothes. For mods: `core.sky_cosmos` and `core.render.own_body`.
- **Spoken lines no longer end up under the bars.** The game keeps count of the bars over the hotbar (health, armour,
  nitro, hunger, experience, breath) and the words move just over the last of them; nitro and armour no longer cover each
  other. For mods: `core.hud.above` and `core.hud.bar`.
- **L'Ospite, last part:** hooked, it shows the real rope, orange, with the grapnel stuck in, and the machine's arms hold
  it with iron cables. The links of its tentacles now follow the curve on a slant too.
- **After the lava, the floor comes back for a reason.** Dado sends the spare platform up: the lava drains, the plates rise
  smoking out of the pit and lock into place, and whoever has fallen down there rides up on them.
- **A coil for the grapple, in the last part of l'Ospite.** By the machine's three dead arms lie coils that still work: walk
  over one and it is fitted on the rope gun, where it is seen. Only then does the rope, hooked, send it a shock after another;
  each makes it a little more solid, until one more arm can grab it. A player each, as many as they are.
- **Rope: more than three times quicker to go up** (Shift, from 3 to 10 metres a second), wherever there is one.
- **The laboratory, after its first trial.** Tools are seen in the hand. With a tool in the hand the right button presses what
  is in front of you, and the tool's controls are written on the screen. The rope's beam glows and the torch lights the
  right button. Nets stand where glass did: they stop a body and not a portal. The Host's two generators are pulled out by
  hand, going in through the portal, or broken by one of its orbs. Entering its room sets off the alarm, and the Host comes
  out of the breach striking. The study has the engineer's station: desk, big screen, tape recorder. The seven pedestals
  before the portal are gone, in saved worlds too.
- **An opening, a body or a model behind glass is seen through the glass**: it was drawn over it.
- **Vehicles and bodies no longer shake.** Whatever another machine moves (other players driving or on foot, creatures,
  Tobia's rig in the chase, the coffins and the weighbridge's giant) goes evenly between one message of the server and the
  next. With two players on one PC, the unevenness of the other one's buggy went from 35-44% to 2-3%.
- **A dragged enemy lies flat and thrashes**, whoever it is: some swam in the air and some were dragged standing.
- **Ropes and harpoons belong to who fires them.** The rope that tows Tobia's rig is seen by everybody; one tied to the
  Road Eater starts from the buggy of whoever shot it, and only they get its bar; the turret shows on the others' buggies.
- **After the Road Eater, and after Tobia is towed in, everybody is taken to the little church**, those on foot too: a
  friend used to stay behind in the canyon.
- **Story**: Tobia is happy to get married, and was swallowed by the Road Eater on his way back: his lines before the
  chase and at the veil say so. Lisandra signed the pact so that they would not both die.
- **The Grand Prix is meaner**: the trikes have a grapple, and for two seconds are pulled along by whoever is ahead, the
  player too, slowing them (a sharp turn or the nitro snaps the rope); from the edge the locals throw bombs, with a red
  circle where they fall. The harpoon on whoever is ahead is now a slingshot, and on a bomb it sends it to whoever is behind.
  One of the three rams, one grapples, one leaks oil. There is a short way through the wrecks, and three cups: bronze, silver
  and gold. The sand slows; whoever goes past the wall of tyres is put back on the track and made to stand; **N** puts whoever is stuck back on it. The trikes' wheels turn. In a saved game the wasteland's land is made again, bag and missions kept.
- **For mods**: on a player's machine `core.mob_pos` gives the place the creature is drawn at, moving at every picture;
  `core.player_body` gives the number the others know a player's body by, for `core.body_spot`.

## 0.25.0-alpha.1 — 2026-12-26

- The protocol is still 139, but update both client and server: the worlds draw with functions only this version's
  client has. Worlds are read as they are. The two newlyweds' worlds have new places: in a saved game the land of those
  two is made again the first time it is opened, bag and missions kept (the old file stays beside it, `.old`).
- **Tobia's wasteland has its second act.**
  - **The weighbridge**, where Tobia is first met: an elegant gentleman after a spare wheel, whom raiders strike to
    become more. Every blow makes two or three copies, which go for you and for the raiders too; one raider has a
    flamethrower; and at the end all of them climb into a giant over six metres tall.
  - **The chase starts for a reason**: you talk to him, he will have none of it, climbs into his rig and drives off.
  - **The Road Eater**, a worm of lorries nearly two hundred metres long, fought from the buggy in three parts with
    Tobia as an ally, who never stops joking about his own gift.
  - **The harpoon is on a turret** on the buggy's roof: the mouse aims it, it always fires, and it drags enemies.
  - **The Grand Prix of the Moltiplicati**, a side mission on an old race track. Raiders with chains, pipe wrenches
    and crowbars; the chained motorcycles and the toll booth are remade.
- **Lisandra's cemetery is whole.** The Celebrante has a life bar and turns the church over with you in it; Lisandra
  fights her own fight beside you; portals you can see through lead to the village and to the cathedral; Death comes
  and goes by a dark door; the letters can be delivered and Lisandra, once calm, spoken to again; the fresh earth has a
  lantern on it. Only the server's owner and admins fly there.
- **The story's conversations are everybody's.** In multiplayer whoever is close to the one who talks sees the same
  lines and answers, and what comes of it, a thing or a step of the story, goes to all of them. In the add-ons' scenes
  too (Pepe and Bruno, Vela).
- **Signs over the heads**: `!` for whoever has a new mission, `?` where one goes on, in the newlyweds' worlds and in
  the villages.
- **Languages**: every line of the two worlds is in English and Brazilian Portuguese.
- **Graphics**: clouds seven times cheaper, and light ones for weak PCs (Options > Video > Clouds); models keep their
  shape in the shade and at dusk; broken glass and pews are drawn in the right order; the faces mods put on creatures
  are drawn.
- **Chess**: a metal set, silver against dark steel, from the table's menu, and a lantern by the square's table.
- **For mods**: `core.hud.tr`, `core.view_free`, `core.view_roll`, `core.mob_hand`, `core.body_turn`,
  `core.stream_ahead`, `core.no_fall` ([docs/API.md](docs/API.md)).
- **Not tried yet**: the two worlds on a phone, and with several players the weighbridge's farewell, the Celebrante and
  the village.

## 0.24.0-alpha.5 — 2026-12-24

- The protocol is 139 (0.24.0-alpha.4 had 138). Update both client and server: the new worlds draw with functions only
  this version's client has. Worlds are read as they are.
- **Two new worlds, the cursed newlyweds'**, each with its gate on the plaza:
  - **Lisandra's cemetery.** You arrive in a crypt, and past its door the camera rises behind your shoulders: a third
    person action game, turned with the mouse, with a lock on, dodges, a double jump, a dash and runs of blows that
    change with the key held, on the ground and in the air. A shovel, a sword, a demon's glove and a scythe, each with
    blows of its own; lost souls to lead back to peace; Lisandra to fight and not to kill; a village stopped at 11:07;
    and the Celebrante in his cathedral.
  - **Tobia's wasteland.** A road under a sandstorm: raiders, a mechanic, a caravan's lost passengers, a buggy with a
    harpoon and the chase after Tobia.
  - Twelve enemies of their own, with their own bodies, moves and weaknesses. Every heavy blow is shown before it
    falls, and whoever is beaten does not come again. The missions stay on the screen; J opens the list. The
    wasteland's second act is not there yet.
- **L'Orco Tarantolone and Borgo Campana**, out in the sandbox. A dancing ogre who knocks down the trees he touches:
  fight him, his attacks drawn on the ground before they land, or beat him at dancing (G), three rounds on a split
  screen with three songs. Keys 1 and 2 there set the sound's delay. Borgo Campana is a village in ruins that can have
  you as its mayor: sites to rebuild, a problem at dawn, trust, taxes and a curfew. `/borgo` says where it is.
- **The game finds the best video settings for the PC.** A test of 10 to 20 seconds starts by itself on the first run,
  and Options > Video > "Test this PC" runs it again at any time, during a game too. It tries up to five tiers, shows
  the best one that keeps 60 FPS and asks before changing anything you had chosen.
- **Items**: each has its icon, and a block made of boxes is held and dropped in its own shape instead of as a cube.
- **Animations**: the arms no longer go through the body in work, sleep and a dozen other moves, and people hold their
  tools the right way round.
- **Fixed**: a gate that could stay shut for good while its world was still starting; bodies drawn black beside
  another world; sounds asked for before a world's media had arrived, which stayed silent.
- **Android**: the APK is back on the release page (0.24.0-alpha.4 had none), with the touch buttons that can be
  changed in Options > Touch buttons. The new worlds have not been tried on a phone yet.

## 0.24.0-alpha.4 — 2026-12-21

- **Windows: Play starts a world again.** The title screen looked for `cnp_server` beside it and the Windows
  package carries `cnp_server.exe`, so every world stopped at "no cnp_server beside this program". The
  protocol is 138 (0.24.0-alpha.3 had 137).
- **Test chambers: portals that cut.** The portals, the gun's and the fixed ones, are flat on the wall: a body or a
  cube going through is cut at the face and the rest comes out of the other end, and you see yourself through them.
  A cube can be picked up and held through a portal, or pushed in to come out of the other one. The cube, the gun,
  the arms and the doors are remade.
- **Android: touch buttons of your own.** The catalogue and the third person have a button on the right. Options >
  Touch buttons changes each button's action, shape, size and opacity, and has two spare places for more.

## 0.24.0-alpha.3 — 2026-12-20

- The protocol is still 137, but update both client and server: the worlds draw with functions only this version's
  client has. Worlds are read as they are.
- **The launcher fetches the add-ons by itself** when it starts, and the newer ones as they come: the fox, the lizard,
  the story's characters and their scenes, loaded in every world. Not the examples, which the button on the Mods page
  still brings. Each can be turned off on the Mods page, or all of them by taking their folder off Paths.
- **L'Ospite remade** on a new skeleton: tentacles of five links instead of three, each of its fourteen eyes on a
  bone of its own, a body that breathes and swells. The eyes look about and blink; shut, they leave a violet socket.
  Every clip is new: at rest it hangs with a wave running down each tentacle; on the move it swims like a squid,
  bent forward, and in the chase (its last form) the tentacles stream behind it, the maw open and the eyes narrowed;
  the laser charges with a tremble that grows and the great eye swelling, and kicks as it fires; the summoning
  curls it up tight with its eyes shut, then throws it open like a flower; it flinches when hit, and its death is
  longer: it writhes, its eyes go out one by one, it slumps. **All its eyes follow whoever looks at it**, the ones
  on its sides and behind straining round too; its body turns to you slowly, so the great eye, now with a slit
  pupil, follows you round before it does. New colours: deep violet, lit from above and dark under, with veins,
  suckers and a line down each tentacle that shine, so it shows in the laboratory's dark. **The orb** it spits is
  remade in cubes: a cracked violet shell on a white-hot heart, two rings of shards turning, a glow and a trail of
  light and sparks; striking a wall or somebody it **bursts in a splash**: a flash, a ring, sparks, a violet mist
  and drops thrown out that fall. Throw and splash have sounds of their own. **Its arrival** is a scene: the
  laboratory's lamps flicker and die, the breach's rim lights going round, cracks of light run across it and it
  tears open on a maelstrom of the void with a heart that beats (a new shader of the engine's,
  `core.render.fx("breach", ...)`), while arcs leap over the ring and motes are drawn in; a point at its middle
  swells, turning, and at the flash l'Ospite bursts out, throws itself open, its eyes opening one after another,
  and roars, a shock wave over the floor and the lamps back on; then the breach shuts to a point. It has a sound of
  its own, from the rumble rising to the boom.

- **Waking** no longer opens a page as you arrive: the engineer says a line, as on coming into the other worlds,
  and a gold question mark of cubes floats beside where you wake; walk into it to read the whole page, as often
  as you like.
- **The garden's little door** on the plaza no longer loses half its hedge: the track's gate, at every start,
  cleared trees up to eight blocks round it and took the hedge's leaves with them; now only those on the gate.
- **The platform game**: a new creature, the **spitter**, a plant in three of the pipes of 1-1 and 1-2 that comes up
  now and then and spits two seeds at the nearest player (a hit; only fire puts it out; it stays down while you stand
  by its pipe), with a sound of its own. The sprout, the spikeshell, the buzzer and the castle's furnace are made
  again of cubes, after concepts drawn with Gemini, and are animated now: a waddle, a scuttle, beating wings, a
  heavy walk; the spitter chomps. `tools/creature_cubes.py` makes such creatures, which a mod moves whole: with
  no bones, or on bones of their own with one loop.
- **The platform game**: dropped into the hole on the move, a body landed beside the level's lane and was kept there
  for the whole run, walking crooked back to it after every fall and off the walkway towards the camera; it is put on
  the lane as it comes out of the sky. Past the pole the walk to the castle's door no longer hangs on the edge of the
  pole's base: it goes round it and into the next level.
- **Through a portal you see who is by its other side**: players, monsters, people and things within 24 blocks
  of the far mouth, in another world or another server as in the same one far off. Before, a portal onto another
  world showed nobody unless its far mouth was by that world's spawn.
- **The track's way in and way out** stand in gates: red and white kerbs, a chequered banner with two lamps, a
  chequered pad in front. The way out's chequered frame, wiped by the paddock's paving, is seen at last.
- **The arpg's town portal** is a rift torn in the air at both ends: a seam of light that opens to an oval with a
  tunnel of stars behind it, a shock wave as it opens, and it shuts again when you come back.
- **The arpg's sounds**: blows, arrows, the sorcerer's spells, the warrior's cry and leap, potions, gold and things
  picked up or falling (a unique or set one rings), a new level, a quest handed in, a town portal, traps. Seen from
  above, sounds are now heard from the character and not from the far-off camera: the creatures' voices and blows
  were silent before. Holding the button to walk no longer swings the arms as if digging.
- **Faces that change**: the robot, the human, the woman, the mole man and the frog man blink, look aside, sleep,
  move their mouth when they write in the chat, smile at `:)`, and show a blow, a long fall, a fight and low
  health (the robot does not look aside). An add-on's species can do the same (the fox and the lizard do).
- **Sounds for every body**: each has steps of its own on earth, stone and wood, a cry when struck, one when it
  dies and a call, for a line in the chat or the new `/call`. You now hear the steps, the blows and the death of
  the players near you, not only yours. The village's mole and toad have their own voices and steps.
- **Creatures and people in cubes**: forty-five villagers, enemies and bosses remade in small cubes, all round, with the
  statuettes and the arpg's idols made again from them. The assault's giant Basoalth runs after you bent forward, clawing,
  with elbows and knees; the butcher holds his cleaver in his hand.
- **Tools**: one of wood, copper, iron, gold or diamond swings as the tool it is, not as a pick.
- **Terrain**: biomes are some five hundred blocks across instead of two hundred, and there are massifs: in the
  peaks and, less so, the tundra and the desert, the ground rises with crests and saddles into the room the world
  was made with. The new world's "Height" of the title screen (`--world-top`) now matters: at 256 the mountains
  reach about 200, at 64 they stay hills with rounded tops. The plaza stands in open plains. In a world made
  before, the ground already explored stays as it was, and new ground meets it with a step.
- **World**: trees keep off the plaza's gates, those of old worlds are cleared round them, and a trunk shows its cut
  from below. A stack or a block dropped from high up lands on the ground instead of ending up buried under it.
  Flying or put high up in a tall world, you can come down again: you were held at y 96 under the clouds, or in the
  air after a teleport, waiting for ground that never came.
- **Weather through the portals**: the rain, the storm or the snow of the world behind a portal is seen through it,
  each world with its own sky: from the track you see it raining in the sandbox, under a grey sky in the opening,
  and hear it through the portal.
- **Mods**: `core.mob_ride` carries a worker on any mod's thing (it lost the last digits of a large id).
  `core.render.eye()` tells a render pass where the eye is, which way it looks and whether the player is in the world
  drawn or looking into it through a portal; `core.render.time()` is a clock to animate it by. A world seen through
  a portal now hears what its server says (`core:net_message`), without ticking, and its code is loaded before
  anyone walks in: what it draws in the opening is drawn even in a world never visited.
  `core.play_sound("core:face_<look>", x, y, z)` has the body nearest to a place pull a face.
  `core.render.slice` cuts a model where it passes through a breach in the sky, and `rooms` in a mod's manifest can
  name the rooms a player's mod is carried to, not only `all`.
- **Half through a portal**, a character, a creature or a ship is cut at the opening and the rest of it comes out of
  the other side, as it already was for bodies made of boxes; into another world it is only cut.
- **Light**: a big model, such as a ship, with its middle inside a block is no longer drawn black.
- **The story's add-ons** (a [repository](https://github.com/giacomo986/CubesAndPortals-addons) of their own): the first meeting with
  Pepe and Bruno, with answers to choose (in Italian), who come and go through rifts torn in the air; characters whose faces change; a crew that walks about the
  Morsalto and the raft, with Vela at the wheel.

## 0.24.0-alpha.1 — 2026-12-13

- Plays only with servers of this version (protocol 137): update both. Worlds are read as they are.
- **A story** ([docs/STORY.md](docs/STORY.md)): you are the engineer whose unfinished machine split the world
  into the themed worlds to keep out a world-eating entity, and took your memory. The first time
  in the sandbox a page wakes you; each key gives back a memory in the first person, shown as you
  take it and again with `/journal`; each themed world has a line the first time you come in; the
  laboratory's credits say its boss was only a sentinel. The pages are Italian only for now.
- **Mods**: `core.mob_undying(id, on)` keeps a creature from ever losing its last point, and
  `core.mob_blows(id)` counts every blow it has taken from any source, not only a player's hand.
- **Vehicles**: a body leaning on one no longer goes through it, and who jumps on one
  under way comes down on it. `core.craft.blocks` makes one of real blocks, which players walk about
  on as it moves (protocol 137; whole cubes only, and not built on yet). The deck of one tipped to its
  side is where it is drawn, under your feet too. Who stands on one under way stands still for
  everybody, walks only when they walk, and no longer slides about its deck.
- **Light**: what is in the open sky near something built high up (a ship, your own hands) is no longer
  black there until the world is loaded again. The shadow of what moves no longer trembles, on a ship's
  own deck above all.
- **Characters**: the human, the mole man and the frog man are remade in small cubes, and there is a
  **woman** (ponytail, long hair or a bob). The frog's spots are on its skin now; its first style is a
  fisher's hat. The twenty pieces of armour are remade in cubes and fitted to who
  wears them, each material with a look of its own; a helmet hides hair and hats. The
  accessories, the jetpack and both backpacks are in cubes too and lie on each body's own neck and
  back; the jetpack's flame is out when nobody flies. So are the eighteen pieces worn in `games/arpg`,
  their trim gold on a unique and green on a set again. A piece a mod
  dresses a player in is fitted to an add-on's species too, and no skin shows at a bent knee under leggings. No two pieces' faces lie in one plane any more, so none flicker. Add-ons may add as many species as they like (251,
  protocol 137), and the Character page goes back as well as on.
- **Statuettes**: in the creative catalogue (search "statuette") there is a small cube statuette of each enemy and of each of the
  village's people; a right click on the ground puts that creature there (`mods/statuettes`, the Inferno's
  too). In `games/arpg` `/arpg idols` gives the same for its enemies and the town's people, in the pouch
  under the bag. The zones' chests and the town's stash there are remade in cubes.

## 0.23.0-alpha.1 — 2026-12-11

- **A new progression** ([docs/PROGRESSION.md](docs/PROGRESSION.md), with every number):
  - **Copper is a tier** between stone and iron: tools (level 1, 190 uses) and armour (10 points).
  - **Gold** digs like iron (level 2, was 0) and lasts twice as long; enchanted, it always gets the
    tier paid for and twice the chance of a second enchantment.
  - **Obsidian** forms where water comes to still lava, and is also made from a bucket of lava and
    one of water on the table (two, the buckets come back); only a diamond tool takes it back; the
    recipe of eight stone and a coal is gone. Water on flowing lava, and lava poured beside water,
    make stone, with a hiss.
  - **Monsters grow** every 300 nodes from the spawn (health up to 1.8 times, quicker blows, more
    experience); easy and hard change their health too. The runner hits for 4.
  - **Experience**: copper, iron and gold give some when mined; the enchanting table has a
    **Repair** button that spends levels.
  - **The jetpack burns fuel**: buckets of lava (90 s) and canisters (240 s), taken from the bag
    by itself, with a bar and warnings; in creative flight stays free.
  - **Oil** (`mods/oil`): rare wells on plains and in deserts, pumps with drill pipes (for lava and
    water too), ducts, tanks, refineries that make fuel and bitumen, and asphalt. The pump, tank
    and refinery are still cubes, with their own textures. A well is a reservoir of a few
    thousand buckets just over the bedrock, which the pump empties to its last cell, crude before
    the lava of a cave; a duct is shaped by its run, reaching out only to the ducts, pumps, tanks
    and refineries beside it; the drill goes through the tar under a seep.
  - **Biofuel**: the refinery also takes crops (wheat, melons, pumpkins) and, with no crude in it,
    makes a green biofuel canister out of sixteen wheat (64 wheat, 4 canisters). The jetpack, the
    furnace and the machines burn it as a fuel canister.
  - **The sandbox kart burns fuel**: a tank of 600 s, filled from the bag a canister (fuel or
    biofuel) at a time, 300 s each, burned only while it moves; dry, you are on foot.
  - **Empty canisters**, white, two from four iron plates: the refinery fills them (two a bucket of
    crude, one for biofuel) and whatever burns a canister gives the empty one back.
  - **The refinery pours into a tank**: with a tank beside it its fuel or biofuel goes in there as
    a liquid, shown amber or green through the glass, and an empty canister right clicked on the
    tank draws a canister off; its crude it takes from another tank beside it.
  - **Oil icons**: the pump, refinery, tank, asphalt and tar show in the bag as cubes seen from
    above (tools/make_oil_icons.py), no longer as their flat top; the duct as a run with flanges.
  - **Tanks** are glass in a steel frame and show their level, in eighths, in the liquid's colour
    (lava glowing); tanks touching face to face are one tank of any shape, up to 512 blocks, filled
    from the bottom a layer at a time and level across each layer; they hold milk too; a tank is not put where it would join two liquids. A block is put against a
    pump, tank or refinery as against any block (it used to open it instead).
  - A block model's see-through parts (glass, a tank's water) are drawn after every solid part and
    from the farthest cell to the nearest, from their front only: the water no longer shimmers as
    the view moves, and a full tank no longer shows through a part-filled one on it.
  - The sea is blue to the horizon: the bed seen through water was shaded only within 32 cells of
    the eye, so the near chunks were blue and the far ones as bright as dry land. Past that box a
    map of the water's surface, 256 columns across, gives the depth, and past the chunks loaded,
    where the bed is not there yet, the sky seen through the sea is drawn as a deep bed.
  - Torches' flames flicker: the flame and its core stretch, narrow and sway, each torch at its own
    point of the clip (the lit cinnabar torch too). Within 24 cells: past that a clip's cells, a
    torch's or a fire's, are drawn still and sixty to a call, as still models are.
  - **Machine parts** (`mods/parts`): iron and copper plates, iron gears, a copper coil, a valve
    and a gauge; the pump, drill pipe, duct, tank, refinery and jetpack are made of them.
  - **The worlds' gifts**: each world's first level of difficulty 4 or more gives, besides the
    chest, something of its own (powered rails, buckets of lava, a diamond helmet, potions, a pocket
    door, a backpack, fuel canisters).
  - **Economy**: sieges and escorts no longer pay rubies the treasury does not have; workers pay
    for tools what their materials are worth and stop buying when their chests are full; torches 32
    a ruby; the crafter mends for rubies; the tower defense gives everything only on the first game
    every 20 minutes; the sky islands want 9 iron for 3 crystals.
  - **Goals**: 25, with copper tools, iron armour, obsidian and fuel.
  - Not yet played by hand: checked by scripts and by every world loading.
- **Icons and models in the hand** for everything that is held: the game tables (cards, chess,
  French cards, scala quaranta), bed, door, flowers and mushrooms, saplings, sugar cane, signs,
  rails and switches, the circuits' wires, gates and chips and the pipes' chips, the minimaps, the
  fast food, the kart, the mirror, the dripstone and the oil's pieces; real textures for the pump,
  tank, refinery, asphalt, circuit lamps, pocket door, bench, stall, trophy shelf and the swamp's
  blocks. Before, they were cubes of one colour or their name written out.
- **No two things of one name**: five different tables were all "Table". Now they are the card,
  crafting, enchanting, French card and scala quaranta tables; own names too for the photo and
  security cameras, the frames, the lamps, the compact blocks ("Block of coal"), the plates, the
  chips, the snow, the shards, the altars and the rest of 61 items that had another's name. A mod
  gives an item a name of its own with a line of `assets/lang` keyed by the whole id.
- **A torch from the left hand**: with torches in the left hand, a right click on a block that
  nothing else takes (no block in the right hand, nothing to open or use) puts a torch there, on
  the floor, a wall or a ceiling.
- **Mods**: `core.worn_item(player, "offhand")` names what is in the left hand, and
  `core.worn_take(player, square, count)` takes out of a worn square or the left hand, which
  `core.take_item` never reaches.
- **/oilwell** (admin): where the nearest oil well is, worked out from the seed even where nobody
  has been yet, with its distance and way; `/oilwell tp` puts you beside its seep.
- **Protocol 136**: a world may have up to 4096 models (was 1024); with the held models the
  sandbox has 1141, and a 135 client cannot join a world with more than 1024.

- **Mods' text grows with the interface**: the counters, bars, panels and hints the worlds draw
  (the shooters, the arcade, the platformer, the track, the action RPG, the card tables and the
  rest) grow with Options > Video > interface size, 1.5x on a phone, where they were small. For
  modders: `core.hud.zoom(x, y, k)`.
- **Title**: the menu leaves the game's name its room at the top; on a phone the name was hidden.
- **Kart track**: a parked kart is got into with a right click anywhere on it, not only on its
  back (the quarter of it in its own cell): the crosshair finds a block whose box reaches into the
  cells round it.
- **Android**: at the chess board and the card tables a button in the menu's place is the right
  click, so their menu opens on a phone too (it could not).
- **Android**: in a kart the stick no longer fires the nitro when pushed to the rim: the nitro has
  its own button, a lightning bolt left of down. The fly button shows only where flying is
  possible; in a kart or a cart it is the way out (F), drawn as a door. In a kart the fire button
  is drawn as the power-up it uses, and back to the last checkpoint (R) has a button.
- **Android**: the worlds' counters in the top right corner stay clear of the chat, menu and bag
  buttons.
- **Android**: jump, down, fire and fly stand higher, leaving the bottom right corner to the
  worlds' text (the shooter's ammo line was under them).
- **Arena (yafps)**: a chainsaw, in the bag from the start: it cuts down any demon in front of you
  in one go (the Guardian it only wounds), and a demon cut down leaves bullets, shells and cells
  where it fell. Three uses, one back every 20 seconds (the bar under its line, SAW on the ammo
  line).
- **Arena (yafps)**: a gun picked up that is already in the bag gives only its ammo, not a second
  copy; the copies a bag gathered before are taken back on joining.
- **Arena (yafps)**: the guns have a bag of their own. Coming in, the bag you carry (the sandbox's)
  is set aside, untouched, and the guns are in the first squares even with it full; going out,
  the guns stay in the arena and your bag is as you left it. A key won there goes out with you.
  For modders: `core.own_bag(mod)`.
- **Front and assault**: the same, their guns in a bag of their own; the front gives its six guns
  each time a player comes into the fight, not only the first time this server runs.
- **Arena (yafps)**: the gazers fly after you: they find their way through the air, round walls,
  up shafts and through doorways at any height, cruise at their own height and weave up and down
  while they shoot, where they used to hang in a corner at one height. For modders: a creature
  registered with `hover` does so by itself.
- **Arena (yafps)**: come too close to a ghoul, an imp or a gazer and it strikes you (a rifle's
  butt, a claw, a bite) instead of backing off to shoot. For modders: `core.mob_close(name,
  damage, reach)`; a model with both clips plays "attack" for the blow and "shoot" for the shot.
- **Arena (yafps)**: a new demon from the third wave, the harrower: tall and bony, with a
  launcher along each forearm whose darts seek you (run across their way, or put a wall between)
  and a fist that hits hardest of all. For modders: `core.mob_homing(name, turn, speed)`.
- **Arena (yafps)**: the Guardian is rebuilt with steel: pistons in its legs, plates on its knees
  and shins, and every stride a clank of metal and a servo's whine. Every fifteen seconds or so
  (more often once it is down to half) it stops, the missile rack on its back swings up over its
  head with an alarm, and eight missiles leave it one after another and seek you: run, put a
  pillar between you, or shoot them down. For modders: `core.mob_pose(id, clip, seconds)`, and
  the event `yafps_game:guardian_now` goes straight to the Guardian; in the arena, `/boss`
  (admin) does the same by hand.
- **Arena (yafps)**: a demon that shoots no longer gets stuck jumping at a step: seeing you from
  the top of the jump made it stop there and fall back (the harrower at the hub's gate platform).
- The debug line's player count counts players, not the creatures and things in sight too.
- **Cards**: spider at the French table, next to klondike: 104 cards in ten columns, built down
  whatever the suit, a run of one suit moving together and leaving the table from the king to the
  ace (it flies up whole to its place at the top); with one suit, two or four. Drag, click and click, or double click to send a run where it
  fits best; the table plays it alone when nobody sits.
- **Portals**: a body thrown by a blow (a demon's shot, a box, a push that adds to its speed) no
  longer goes through an opening onto another world for a second: in the arena the demons' shots
  threw the player back out through the door they had come in by.
- **Gamma** in Options > Video, 1.0 to 2.5: it bends the light, lifting the dark and leaving the
  lit nearly as it was (brightness, beside it, is a floor that flattens). 1.5 on a phone, also
  on one that already has its options.
- **The arena and the Inferno are no longer black** where no lamp reaches: each has a glow of its
  own (cold in the arena, red in the Inferno), and the arena has more panels: low along the hub's
  walls, a band round its columns at eye height, along the foundry's catwalks and round the
  reactor. For modders: `core.world_glow(r, g, b)`, a world's least light. The new panels are
  built with a new arena; one already made keeps its old walls.
- **Android**: the screen stays on while the game is open. The phone dimmed it after a minute
  without a touch, and the touch that woke it was the phone's: "Play has to be tapped twice".
- **Cards**: klondike's cards no longer fly in from where the last deal left them (every deal its
  own card numbers, as spider's).
- **Arena (yafps)**: an infinity after PISTOL: it never runs dry, and "B" below is the chaingun's.
- **The backrooms, the chambers, the lab and the arpg's town** have a glow of their own as the
  arena and the Inferno do (core.world_glow): dim where no lamp reaches, not black.

## 0.22.0-alpha.1 — 2026-12-08

- **Android (new)**: the game runs on Android phones, an arm64 APK for Android 8 and up
  (`cubes-and-portals-0.22.0-alpha.1-android-arm64.apk` on the release page; it is signed with a
  test key, so the phone asks to allow installing from this source). It carries its own world
  server, so single player works offline and other servers can be joined. Touch controls: a
  joystick on the left, dragging on the right to look, tap to use, hold to dig; buttons for jump,
  down, fly, the bag, the menu, the chat and fire (held, and dragged to aim). The on-screen keyboard
  comes up for world names and the chat. The first world entered measures the phone's graphics and
  picks a setting; everything can be changed in Options. The APK is 55 MB; the first start copies
  ~500 MB of game data. Details and limits: docs/ANDROID.md.
- **Text and panels sharp at low resolution**: when the world is drawn at a lower resolution, the
  HUD, menus and text are now drawn at the window's own, not blown up.
- **Fixed**: the progress bar while a world starts went back and forth; it now only grows.
- **Furnace**: a smelt left going when the server stopped is made when it starts again; the
  furnace's clock follows the real time.
- **Windows**: going back to the title screen no longer asks for the password again; the launcher
  and the update check no longer flash a console window when they download.
- **Flatpak**: the app id is now `io.github.giacomo986.CubesAndPortals`. A Flatpak installed before
  has to be installed again; its worlds stay in `~/.var/app/io.github.giacomoperin.CubesAndPortals`
  and can be copied over.
- **For modders**: `core.get_block` answers nil where the column is not in memory, instead of air;
  `core.node_solid(nil)` is true and `core.node_name(nil)` is empty. Every mod that ships was
  gone through: what is not known is not dug, burnt, pushed, flooded or forgotten (signs, cameras
  and chips in a column away are kept).
- **First run**: the debug lines (F3) start hidden for somebody playing for the first time.
- **Assault**: sounds of its own -- a stronghold taken, the pylons and the shield, Basoalth's orbs,
  his rising, steps and roar, the hall coming in, the way home, the shop and the ziplines.
- **No loading in the game**: entering a world, the title stays up ("Entering ...") until the
  ground round the spawn has arrived and been drawn. `/tp`, `/go` and being sent to another room
  load the destination first and go after a countdown (3, 2, 1, longer while it is still coming, 12 s
  at most), playing on meanwhile. Where you come back after dying is always loaded.
- **Sky**: far from the middle of the world (a few thousand nodes) the clouds no longer break up
  into squares.
- **High up**: above the top of the world (a `/tp` to y 100, flying) the ground below is still
  sent and drawn; it used to be only sky.
- **Far out**: a million nodes from the middle, block edges are straight and shadows smooth again;
  they zigzagged and came in steps. An opening from near the spawn onto one that far shows the
  same picture as onto one nearby. Walking, creatures, karts, machines, crates, an opening seen
  in an opening and what mods place are exact there too: every position is a double, on both
  sides and on the wire (protocol 135: older clients and servers cannot connect).
  At a hundred million nodes the world no longer flickers away when turning (the sky showed
  behind it), the clouds stay soft, `/tp` takes coordinates that far exactly, and blocks can be
  dug and placed up to a billion nodes out (they stopped at 16.7 million).
- **Spawn**: in a world with hills and no plaza the spawn was under ground, and a player who
  died came back inside a hill; it now stands on the surface above.
- **Far out, the rest**: past a million nodes a block a mod placed while players were near reached
  them at the wrong cell, and so did `core.watch_cell`; now right at any distance. At a hundred
  million, where a player left off, their bed, a mod's `core.player_place`, drops, creatures a mod
  spawns or moves, a ledge to hang from, a belt or rail, a seat on a moving machine, a blueprint's
  ghost, 3D text, `core.view_cut` and storm funnels were up to 8 nodes off: they are exact.

MINOR goes up: the server speaks protocol 135, so clients and servers before this version cannot
connect to it.

## 0.21.0-alpha.9 — 2026-12-07

- **Card tables**: scala quaranta on its own table, and a French table with burraco, canasta,
  machiavelli, hold'em, blackjack, hearts and klondike; bots fill the empty seats, the rules are in
  each game's menu. Cards are dragged in the hand and on the table, the wheel zooms on the felt, the
  middle button held leans over it; each player picks in the table's Options how cards rise and
  fly. One of each table stands on the plaza, and both can be crafted.
- **Track**: the Inferno track races in both rooms: places, minimap, board, power-ups and podium
  agree on both sides, bots drive there too, and racers still in the Inferno at the end are brought
  back for the podium.
- **Kart engine**: a two-stroke recorded at five revs, crossfaded with speed, quieter; its start is
  11 dB softer.
- **Options > Video**: the block outline can be hidden (also F9).
- **Launcher**: the Mods page gets the add-ons repository in one click.
- **Fixed**: a local package could carry keys left by a server run in a game's mods.

The server speaks protocol 134, as alpha.8's.

## 0.21.0-alpha.8 — 2026-12-04

From a player's report on Discord:

- **Fixed**: a cart going up or down a block on rails stopped there with the view stuck; the
  server kept putting it back.
- **Rails** turn while they climb: a curve right at the foot or the top of a slope no longer throws
  the cart off, and spiral railways work. Lay rails as usual, they take the shape by themselves. A
  curve already laid takes it when a rail beside it is laid or broken.
- **Fire** rests on the face it was lit on, flickers, and burns slower: a plank lasts about two
  minutes.

The server speaks protocol 134, as alpha.7's; for the curves both the game and the server want this
version.

## 0.21.0-alpha.7 — 2026-12-04

From a player's comment on YouTube, and fixes before the video:

- **Fire**: the lighter (the flint and steel, one item: iron and flint, or coal; 64 uses) lights a
  fire on the face of a block. Fire burns wood, leaves, wool and plants, climbs trees and burns
  houses down, goes out by water or with nothing left to burn, and sets players, animals and
  zombies alight. It spreads at most twelve steps from where it was lit, so a forest does not burn
  away; `/rule fire_spread off` keeps it where it was lit. A **bucket of lava** is filled and poured
  like a bucket of water.
- **Mirrors** (a pane of glass and an iron ingot, two of them): hung on a wall they show the room
  and you in it, in first person too; mirrors side by side are one glass.
- **Cinnabar torch**: a real red torch, standing, on a wall and in the hand. A torch on a block of
  cinnabar dust no longer blinks on and off.
- **Chat**: typing `/` lists the commands that match with what they do; `/help WORD` finds one.
- **Options**: the music has its own volume, beside the game's.
- **Track**: a race ends a minute after the first finisher; bots that have finished drive on
  slowly instead of stopping across the road; whoever laps on their own after a race gets no
  podium; Space near the line hops again during a race.
- **Fixed**: buried in sand you could not always dig out and the view shook; typing letters with
  accents in chat; the scaffold could not be broken; a cart stopped on rails climbing more than
  four blocks; snow and rain rose with you when you jumped; the server lagged while new ground was
  made for a player.
- **Removed**: Ctrl and a click no longer move a portal's end.

The server speaks protocol 134; alpha.6 clients still join, without the commands' help.

## 0.21.0-alpha.6 — 2026-12-02

The packages of 0.21.0-alpha.5 were never published: its macOS build failed. This alpha has all of
it, and:

- **Fixed**: the macOS package builds again (a warning in Luau's headers stopped it).

- **Tools**: `tools/film.sh`, a world to shoot video in: the clock and the weather stand still, no
  hunger, `/mark` and `/shot` keep camera places across rooms; [docs/VIDEO.it.md](docs/VIDEO.it.md) the
  outline of a video of the game. `/look` and `/lookat` aim the view exactly, `tools/film.sh --server`
  keeps the server up between clients, and the client's `--played` makes a scripted run look and sound
  as one played, to film it.

## 0.21.0-alpha.5 — 2026-12-02

- **Trophy shelves** are made (three planks under a gold ingot) and put down wherever you like; a
  right click picks which of your trophies each one shows. Your room no longer lays two rows of
  unbreakable pedestals by itself: those already there are shelves now, broken like wood.
- **Your own room** starts as an open wooden platform of 16 by 16 floating in the void, the door
  back out on it, for you to build on and widen; no more a whole world like the sandbox. A room
  made before stays as it was.
- **Track**: a lap no longer starts by driving over a start line. At the line, Space opens a menu:
  laps on your own (put on the line, a count of three), a three-lap race against five driver bots,
  or a race with the players waiting at that line once all of them are ready. Everybody goes on a
  random grid, places and laps are on the screen and the order of the finish is said at the end.
  The bots drive karts with a player's physics, loops, wall rides and the portal included, each
  in its own colours, take the item boxes and use what they get (and are hit by yours), keep to
  lanes of their own, and race on the Inferno track too, through both rooms; a players' race goes
  through the Inferno as well. Space at a start line is no longer a hop.
- **Track**: karts that touch push each other apart by half of the knock each, a bot included,
  and on a loop, a wall or a bank only along the road; a bot knocked off its line tries to get
  back to it a moment later. Loops and wall rides have a back with some depth: karts going round
  no longer show through them. Driving over a start line with no lap begun says to press Space;
  driving right away from the track is going back to the pits: out of the race, or the lap on
  your own stopped.
- **Track**: two new power-ups -- the winged blue shell flies over the track for whoever leads and
  bursts on them and those near, and the bullet turns your kart into a bullet that flies along the
  track by itself for a few seconds, through everything. The lightning strikes out of the sky and leaves static crackling
  on the karts it slowed. A race ends when you finish it -- FINISH, your place and time on the screen, the clock stopped,
  then the race's board -- the bots still racing placed after you;
  bots set off forwards (they backed off the grid), and go round a loop however slow they are.
- **Track**: a sixth timed track, the portal track: two lanes with a finger out of its south side
  (a hill, a hairpin, a jump back) and a portal across its left lane that skips it.
- **Track**: a podium by every track's start line. When a race is over the first three stand on
  it, each with their own kart parked in front, the winner lifting a gold cup over their head and
  the others waving, and the camera turns to it for a few seconds.
  Each stands as they are, their species in their colours, their kart with its garage parts.
- **Track**: a minimap in a race, on the right of the screen: the track and where everybody is --
  you white, the bots orange, other players blue.
- **Track**: the podium stands where the camera on the road sees it, in the open: one built
  behind a hillside or under a loop moves, and by a start line in a cutting (the Inferno track's)
  a bay is dug for it out of the rock. The ring's no longer loses its steps when the server
  restarts. Getting out of the kart during the ceremony gives you your own view back.
- **Track**: "at a start line press Space" shows for a few seconds after getting into a kart and
  then only near a start line, not all over the paddock. A kart can be got into, and the fast
  food's counter used, with food in hand: the click was taken for eating.
- **Track**: a kart through the portal no longer sometimes starts again from standstill on the
  other side.
- **Track**: the loops track can be lapped at last: its checkpoint over the tall loop to the left
  stood where no kart crosses it upside down.
- **Track**: in the Inferno the ghost kart has its driver, and once the key is won it runs the
  record's own pace. The engineer's lap for the key is 24 s (it was 32).
- **Track**: the hunger and experience bars are there too, as in the Inferno the track crosses
  into, and driving a kart costs no food. A fast food in the paddock, with a drive-through:
  on foot the counter hands out burgers, sandwiches, fries and sodas; in a kart, order at the
  menu board and collect at the window.
- **Track**: the kart's engine starts with its own sound when you get in, and climbs in pitch as
  you speed up instead of getting louder; tyres squeal when the kart slides.
- **Fixed**: the first crossing into another world stuttered for about a third of a second.
- **Fixed**: a kart coming out of a portal stumbled: its wheels started still and braked it.
- **Fixed**: on a slow machine a kart crossing at full speed was refused at the Inferno's frame.
- **Fixed**: a kart stuck against a wall among creatures was pulled back at every blow.
- **Chambers**: test chamber 18, with the funnel and the angled panel. In a funnel you move with
  the walking keys and drift back to the middle when you stop; Ctrl lets go of it. Chamber 18 can
  turn up in a survival site.
- **Wastes**: the helper has an old name and heals fast enough to see; the warrior's leap is a
  real jump with its own moves, and the blow lands where it comes down; what creatures drop lands
  where it can be picked up; walls between the camera and you are thinned.
- **Sky islands**: the Manta's rods are guarded by squalls; the storm glider has its own wing;
  gliders turn in wide curves and bank into them.
- **The base** has sounds: guns, gates, pickups, waves, the demons' voices. **Backrooms**: the
  poolrooms have their own sound of water.
- **Sandbox**: half as many trees on ground made from now on.
- **Faster**: plants are drawn many at a time (a forest by the plaza from 50 to about 600 fps),
  and the views through the plaza's openings cost less (169 to 230 fps at its worst corner).
- **Fixed**: a world's health maximum (the wastes') no longer follows you into other worlds.
- **Passport**: post to a friend server waits until that server says it has it.
- **Add-ons**: they have a repository of their own (CubesAndPortals-addons), bring their own
  pictures and kart parts, and players' skins show in every world and through a mouth. The
  launcher has a Paths page for more folders of mods, can link a folder instead of copying it,
  and of two copies of one mod loads one and says which.
- **Keys**: every text that names a key shows the one you set in Options > Controls.
- **Staff**: `/lab` and `/vlab` are admin commands; every command is in
  [docs/COMMANDS.md](docs/COMMANDS.md).
- **Modding**: what a mod kept with `core.storage_set` can be read while it loads, and a key written then
  is saved (before, the store was read only after the mods).
- **Modding**: `core.view_cut`, `core.sound_loop_gain`, `core.sound_loop_pitch` (protocol 132), `core.craft.make`'s
  `"kart"`, `core.craft.place` and `core.ecs.wear`, `{key:NAME}` in any text,
  `track_game:kart_part`, a mod's pictures beside its `init.luau`
  ([docs/API.md](docs/API.md), [docs/MODDING.md](docs/MODDING.md)).
- **Tools**: `tools/typecheck.sh` checks again: since a Luau update it had been checking nothing
  and saying "0 type errors"; it now stops when the checker itself fails, and the 27 errors it
  found are fixed.
- **Tools**: `tools/track.sh --lap NAME[:LAPS[:bots]]` drives laps of a track by itself, or a race
  against the bots.

## 0.21.0-alpha.4 — 2026-11-28

- **Backrooms**: the endless suburb, a fourth level over the poolrooms: streets and houses all
  alike, empty, lit by street lamps; reached by stairs and holes and portals, the deep backrooms
  too (a new backrooms world: they are now 96 high). In the party, clowns that come at you only
  while you do not look at them; real balloons. A Smiler puts out the lights of the room it is in.
- **Backrooms**: a pool's ladder stands in the water, with no hole of air down the pool's side.
- **Fixed**: cooked fish can be eaten. A brown mushroom, a honeycomb and a sugar cane are a small
  bite each.
- **Fixed**: blocks a world changed could stay undrawn until you walked away and back (gel on a
  floor, a hidden portal's island).
- **Fixed**: blocks a world lays while you play (a light bridge, a hidden portal's place) could
  stay missing on your screen while the server had them: you stood on nothing, or stuck in a bridge.
- **Inferno**: the guardian of the heart has a health bar over the screen, and every few seconds
  throws a ball of fire that lands near you and sends a wall of fire along the floor: jump over it.
- **Track**: the ghost kart faces the right way, has a driver and tips as the kart did.
- **Tower defense**: turrets have icons and are held as small models; `/go defense` lands on the
  field.
- **Chambers**: gel drops fall slower.
- **Staff**: `/go [ROOM]` lists the rooms or takes you to one's spawn, `/tp X Y Z|X Z|NAME`
  moves you in the room you are in; each world has an admin command of test shortcuts (`/chamber`,
  `/labphase`, `/track`, `/arpg`...), listed in [docs/COMMANDS.md](docs/COMMANDS.md).
- **Fixed**: blocks a mod lays again (the assault's escape tunnel after a retry) could stay drawn
  broken on a client while the server had them whole: a block change overtook the chunk it was in.
- **Fixed**: leaving a world while the cursed ghost held you left you walked by it, unable to
  break free, when you came back.

## 0.21.0-alpha.3 — 2026-11-24

- **Tower defense**: a new world behind a gate on the plaza, alone or together. Monsters of the
  other worlds come through a rift and walk to a crystal; five turrets built at a bench out of what
  you mined (arrow, fire brazier, frost, lightning, portal), upgraded to level 3, barricades the
  monsters walk round, and a boss every fifth wave. The turrets turn to their targets and what
  they fire is seen: arrows, fire, frost, lightning, portals. Each aims at the nearest, furthest,
  furthest along, furthest back, strongest or weakest monster, as its panel is set. Every wave held gives materials to
  keep; `/defense` shows the records.
- **The cloud world**: a new world behind a gate on the plaza: islands without end over a sea of
  cloud, bridges, sky crystals, **owl men** in villages (they walk, glide between islands, trade
  and tell the way), and **updrafts** that wander slowly and throw you back up from a fall. At the
  end of the sky road the **Cloud Manta**, a boss for one or several, its health on screen: its
  gusts are seen flying, lightning rods bring it down, owl men fly in to help, it is fought on the
  centre island, then the bridges fall and it is finished gliding. It gives the **storm glider**,
  a glider the storm's winds keep lifting, which works in every world.
- **Engine**: `core.cloud_sea(base, top)`, the sky's clouds drawn a second time lower down, for a
  world of islands.
- **Backrooms**: two newer levels, district by district in place of the old ones: the hotel
  (red carpet, corridors of shut doors) and the party (pink walls, confetti, balloons, cakes). And
  the **deep backrooms**, a world of their own behind a pink door near the way in: more of the new
  levels, and portals that lead somewhere else every ten minutes.
- **Trophies**: twenty, for the worlds you go to, the seven keys and five portals hidden out on
  the land. Their cups stand on a shelf in your own room; `/page trophies` lists them, with a hint
  and which way from the spawn each hidden portal is.
- **Five hidden portals** in the sandbox, where the seed's ground has room: an old well with a
  rope down it, an arch on the highest ground that opens only in winter, a frame on the floor of a deep lake, a door in a
  hillside and a ring of standing stones that opens only at night. Each leads to an island in the
  sky or a cave of crystals, with a diamond and five rubies for whoever gets there first.
- Going through the platform game's or the arcade shooter's gate counts as going to that world.
- **Ghosts of your own**: each player's best lap on a track is kept as a ghost too. `/ghost mine`
  races your own, `/ghost NAME` a friend's, `/ghost record` the track's record, `/ghost off` none;
  `/laps` lists everybody's best lap on the track, not only the five on the board.
- **Several tracks of pieces in one world**: each start line put down is a track of its own, with
  an owner; only the owner takes its lines away, and a player may have eight. Before, a new start
  line took the previous track away, whoever had built it.
- **Minimap**: a map, a compass and a gold ingot make one; anywhere in the bag, it keeps a small
  map of the land round you in the top right corner, as built, with portals and villages. Two
  upgrades: the seeking minimap (four lapis) marks hidden portals within 128 nodes, the deep
  minimap (a diamond and two rubies) shows diamond, ruby and gold underground.
- For mod writers: `core.map_cell(x, z)` on a player's machine, the top of a column and its colour.
- **Shortcut portals on a track**: `/pieces` gives a portal tool; two clicks on a road put a pair of
  portals across it, and a kart driving into the first comes out of the second.
- For admins: `/trophies sites`, `/trophies go ID [place] [NAME]`, `/trophies home [NAME]`.
- For admins: the history of changed blocks (`/inspect`, `/rollback`) is kept only with
  `--block-history`; without it nothing is written down.
- For admins: `--map-tiles DIR` draws a world file seen from above, as PNG tiles and an
  `index.html` that shows the block coordinates under the pointer. With the server off, or on a
  copy made by `/backup`.

## 0.21.0-alpha.2 — 2026-11-22

Plays with 0.21.0-alpha.1 (protocol 131) and keeps its worlds.

- **Interface size** in Options > Video: auto, small, normal or large. The bar, the bag, health,
  chat, notices and every panel grow or shrink; auto picks by how big the screen really is.
- **Panels fit the screen**: one too tall (the robot's) is drawn smaller instead of running off it.
- **ESC closes** the robot's, the workshop's, the portal's and the territory's panels; the
  enchanting table's no longer breaks on it.
- **The first goals can be done**: Wood counts every tree's log, any log makes planks, and each
  wood's planks turn into plain ones, so the wooden pick, the boat and the bed can be made from
  the first tree. The hints say the real recipes, and **J** opens the list of all the goals.
- For mod writers: `core.hud.scale()`, the interface's size factor.

## 0.21.0-alpha.1 — 2026-11-22

**Does not play with 0.20.0-alpha.1** (protocol 131): the colour of the light through a block,
the words Tab finishes in the chat, a chest's tabs and a creature's clothes are new on the wire.

- **Stained glass colours the lamplight through it**: a torch or a lamp behind red glass lights
  the floor red. Daylight still comes through white.
- **Typing has a caret**: the chat, the fields of mods' panels, the title screen's fields and the
  chest's search box move with Left, Right, Home, End and Delete. In the chat, **Tab finishes** a
  command after a `/`, or a player's name; Tab again goes through the others that fit.
- **Signs' words fade out with distance** instead of popping.
- **The first hour**: the goals now run as a guide -- a log, a wooden pick, through a gate and
  back, a key, a bed, then the rest -- and the next one is shown small on the left with its hint
  (`/goals hide`, `/goals show`).
- **Errands are drawn on the map**: a carry's way to the other village, an explore's place and
  the way back to the mayor.
- **Bones and flesh have a use**: two bones make six bone meal, which puts a crop up a stage at
  once; the farmer buys bone meal, the fisher buys flesh for bait.
- **Circuits**: wires, insulated wires and cables go on walls and ceilings too, and round corners;
  **bus gates** (AND, OR, XOR, NOT) work on a cable's sixteen channels; the **chip bench** saves a
  built circuit, with its input and output pins, as a chip that runs it wherever it is put down.
- **Two new test chambers**: 16, a **light bridge** laid through the portals over a pit; 17,
  **gels** poured through the portals -- blue throws you over a wall, orange lets you run a gap.
  A survival site's chambers are now a row of its own, picked for its hardness and some of them
  mirrored, kept across restarts.
- **Cards as items**: whoever wins a hand at a card table keeps one of its cards. Each of the forty
  has its own picture, can be held and put down, and the village museum wants all of them for its
  plinths (the seven of coins pays best). A seat behind a wall is no longer offered, and the fan
  of cards sits above the fists.
- **Sound loops are heard through portals and windows**, the way round, like other sounds; a mod
  that breaks takes its loops with it. **New loops**: lava rumbles, a driven kart's engine (louder
  as it goes faster), the balloon's burner, and quiet music by the land (plains, desert, cold,
  sea; `--no-mod music` to do without).
- **Where a blow came from**: being hurt reddens the edge of the screen for a moment, deepest on
  the side the blow or arrow came from, and all round, fainter, for a fall or a burn.
- **The cursed ghost** (`mods/ghost`): a new creature of the dark, by night and in caves, rare. From
  afar only a shimmer; if it reaches you it takes hold, walks you towards the nearest drop or other
  monsters and throws things out of your bag, until five blows break it, yours or
  other monsters'. It floats, reaches,
  clutches and dies on a skeleton of its own.
- **Karts**: an item box gives the leader what defends a lead and the last what catches up, and
  the HUD shows your place. A **ghost** drives the track's record lap beside you (on the Inferno
  track, the engineer's). Karts **bump** each other apart.
- For mod writers: `core.node_glass(id, opacity, tint)` lets light through in the block's colour;
  `core.player_launch(..., add)` adds to the speed instead of setting it, and moves a kart too;
  `core:hurt {player, damage}` says a creature's blow or an arrow struck a player;
  `core.render.model(..., alpha, tint, clip, time)` draws a model seen through, tinted and posed by one of its clips; `maps:route` takes
  `~R;` before the points for an end reached within R.
- **The prop hunt is gone** from the arena's gong, which starts only the fight now.
- **Karts are single-seaters**, and power-ups act only on the track they are used on: lightning,
  ink, a homing shell's target and a star's touch reach that track's drivers alone.
- **Arpg**: painted inventory pictures in five rarities; a belt of three potions by the globes;
  merchants buy back the last twelve things sold; eight materials from creatures, props and chests;
  fourteen quests in four chains, with marks over who gives them; the Butcher and the Keeper remade;
  weapons, shields and worn pieces made anew for every species; chests and the town's stash are
  models now; the crypt's way out is a sealed corridor and a room of its own, its stairs half steps.
  A **helper** for warriors, hired at the gate warden: it follows, fights with the weapon it is
  handed, wears eight pieces of gear, drinks your life potions and is raised at the warden when it
  falls. **Traps** hide in most areas past the first (fire, shock, spikes, frost, gas, or a horde).
  The creature under the pointer is **outlined**, the one being fought in gold; a kill quest's
  count shows on every kill and its creatures come back if too few are left; the Butcher's den
  shuts with a wall of red light while it lives; a drop into the crypt's lower floors puts you
  back at the top of the steps.
- **The creative catalogue has tabs** by kind of item, and a search box.
- **Fixes**: a meteorite no longer comes down on a cave floor beside a player; an errand is taken
  from the village board; a path that ends on a bridge has its signpost; the garden's ants walk
  side by side and no insect strays out of the little door; a helper robot's quarry winds down
  past 24 layers (96 at most) on the side of its base clear of what a player built; F8 no longer
  shows a lake's bed; an old furnace sorts what was in its wrong rows; doors open for lit
  insulated wire and for a lit gate facing them; a world with no file no longer grows its
  temporary file without end.
- For mod writers: `core.is_liquid(id)`; `core.keep_loaded` keeps at most 256 columns for all the
  mods of a server together; `core.mob_wear(id, slot, model, tint)` dresses a creature;
  `core.container_tabs` gives a container tabs; `core.item_kind(name)`; `core.outline(id, r, g, b,
  px, a)` draws a rim round a creature and `core.cursor_creature()` says which one is under the
  pointer.
- **Libraries updated**: raylib 6.2, Luau 0.748, Flecs 4.2.0, Jolt 5.7.0, SQLite 3.54.1.

## 0.20.0-alpha.1 — 2026-11-20

**Does not play with 0.19.0-alpha.1** (protocol 127): a room of a server of several, past the
first, is gone into only with a ticket signed for that room, which an older client does not ask
for.

- **No more green flashes in the front's sky**: the far end of a window (the gallery's map over the
  field) is drawn from nowhere, and its opening no longer played -- in the sky, at every change of
  the world's portals -- nor the window's own, in the gallery's floor, over and over.
- **Rooms are entered only through their portals**: joined straight, a room past the server's
  first is only looked into; a ticket for one room no longer lets into another of the same server.
  `cnp_join_probe --room NAME` joins a room straight, for testing.
- **Right after joining**, the creatures, rails and things in hand near you are read before the
  rest of the world's models, and a rail or another model block not read yet is drawn as its
  boxes instead of not at all.
- **A room starting while the server runs** no longer stops the others: they stood still for up to
  three seconds while an inferno room loaded, now for about a quarter of a second at most.
- **A survival world's gates** let go of the portals nobody is near, so portals between rooms
  built by hand have mouths to borrow there too.
- **A prop hunt's blow finds the hider every time**: it found nobody when the hider's body had
  an id used before (somebody who joined after another left). For mod writers: `core:hit`'s
  `target` is the id every other call takes, as `core.spawn_mob` gives it, and no longer a number
  `core.body_player` could not read.
- **A prop hunt's hider is struck where their block is**: no more blows landing on the empty air
  above it or missing its lower edge, and a hider disguised as a slab, a stair or a fence is drawn
  that shape, not a whole cube.
- **Stacks lying on the ground are saved with the world**: after a restart they are where they
  were, worn, enchanted and coloured things included, with the rest of their five minutes to run.
- **A parked kart keeps its last driver's paint and parts** for everybody, past a restart too, and
  blocks at its real size, not one block's.
- **Chess**: an opponent who leaves half way (quits, walks off, goes through a portal) is waited
  for 60 seconds; then the game is the one who stayed, and the board is free for a new one.
- **Sound loops go round without a hole**: rain, engines, ambiences no longer stop for a frame each
  time round (over a fifth of a second on a slow machine).
- **A player a world's code sends to another room** (`core.room_send`) no longer crashes the
  client on arrival.
- For mod writers: `core.cell_look(x, y, z, tint, pieces)`, on the client, dresses the model a
  cell's block is drawn with, as `core.ui_model` does a preview.
- **The documentation is in Portuguese too**: `docs/`, the worlds' guides, `contrib/` and this
  changelog, beside English and Italian; `docs/API.md`, generated, is in English.
- **For testing**: the timed client can left click (`--click-at x,y,z[,s]`, `--left-at t[,s]`) and
  record what it plays (`--record-audio FILE.wav`, on a sink nobody hears with
  `tools/null_sink.sh`); `tools/audio_check.py` says when there was sound and how loud.
  `--left-at t,s,x,y` puts the pointer there for the press (fractions of the screen: from above,
  as in the arpg, the click goes where it is), and `--left-at` can be given more than once; a walk
  the world's code steers (`core.walk`, the arpg's held button) now walks in a timed run too.
- **The front and the assault share their guns, grenades, bots and machines**: one file both
  load (`battle.luau`, front_game's; the assault's is a link to it), so a fix to one is a fix to
  both. Two fixes only the assault had now reach the front: a tank stuck on a crater's lip is
  lifted out after a moment, and the soldiers in a machine move with it in the same tick instead
  of a tick behind. A mod's file can now be a link to another mod's: it is packed, and sent to
  players, under the name it has in the mod.
- **The workshop**: `/workshop` takes a player to a flat room of their own where the pieces of
  levels (zones) are made without coordinates: a wand picks the box by two corners, drawn on the
  screen, and a panel names it, says what it is for, saves it, lays a level of it to try (and
  back) and proposes it. Blocks put down there are not used up and blocks dug give nothing; the
  bag is the same in every room, so there is no catalogue. A server needs the template
  `[room workshop-*]` in its rooms file; the title screen's worlds and `tools/track.sh` write it.
  Any portal frame's menu has "my workshop" too.
- **The owner can come into a player's own room or workshop** by its name: the server read the
  player's name after asking whether they may, so `--owner` was refused as a stranger.
- `--no-plaza`: a room without a plaza and nothing else of survival's (the workshops have it).
- **Chambers made in the workshops**: the workshop has the chambers' blocks, put down with a brush
  from a palette (no bag: `/workshop blocks`), and a new one, a pit's bottom. A chambers level laid
  out of zones works by rule -- each button, push button, target tile and turret holds the door
  nearest it, vents drop cubes, plates throw onto the nearest target, a pedestal gives the gun. The
  fifteen chambers stay; a survival site's level is made of the approved zones when there are any,
  and the last room has a button for more chambers, harder each one done.
- For mods: `zones:watch` / `zones:block` tell a world where its own blocks were laid.
- **The arpg made in the workshops**: the workshop has the arpg's blocks too, and a survival site's
  lands are laid out of the approved arpg zones when there are any -- packs where the `mob`
  markers are, the lord at the `exit`, chests at `loot`, things to break at `trigger`.
  `/zone try` now lays a level with its floor at the player's.
- **The backrooms made in the workshops**: their blocks in the workshop, and a fresh survival
  site's level laid out of the approved backrooms zones -- in at the `start`, the radio leading to
  the `exit`.
- **The parkour made in the workshops**: its blocks in the workshop, and a fresh survival site's
  course laid out of the approved parkour zones -- its pads the places a fall comes back to, the
  `exit` the summit.
- **The Inferno made in the workshops**: its blocks in the workshop, and a fresh survival site's
  fortress laid out of the approved inferno zones -- its braziers to light, its gate, the guardian
  at the `exit`.
- **The front and the assault made in the workshops**: the front's field between the bases is laid
  again out of the approved front zones at every round (their `key` markers the points), and the
  assault's valleys before its first three strongholds out of the approved assault zones. For mods:
  `zones:scatter` lays zones side by side over a field made flat.
- **Proposed zones**: `/zone propose` asks the admins, who are told, and `/page zones` lists what
  waits with show, approve and refuse; `/zone show` lays one zone alone to look at.
- For mods: `core.room_send` starts a room of the rooms file that is down (or one its template
  makes) instead of answering 0; `zones:do` runs a `/zone` line as a player said it.
- **A mod's handler that emits an event of its own** and then changes a text field of the event it
  is handling no longer crashes the server or hands back text from freed memory (it stopped the
  front's server in a debug build).
- **`cnp_netshape` on Windows**: the relay that makes a link slow and lossy builds and runs there
  too; the Windows build used to stop on it.
- **For developers**: about thirty more compiler warnings on the engine's own code, a debug build
  that checks every container index, and a server that frees its mods' memory when it stops --
  each game used to leave tens of megabytes to LeakSanitizer. How to build with AddressSanitizer:
  [docs/BUILDING.md](docs/BUILDING.md#warnings-and-sanitizers).

## 0.19.0-alpha.1 — 2026-11-19

**Does not play with 0.18 servers** (protocol 126): a world's code may be on `api = 2`, which a
0.18 client cannot run. Worlds are read as they are.

**Mod API 2.** A call that answers yes or no (`core.loaded`, `core.node_solid`, `core.has_perm`
and 139 more) gives `true` or `false` to a mod that says `api = 2`; one that says `api = 1`, or
nothing, keeps getting 1 or 0. Every mod in the game is on 2. How to move one:
[docs/MODDING.md](docs/MODDING.md#api-that-is-which-engine-the-mod-is-written-for).

- **A mod an error switches off is said in the chat** of the admins in that world (the `logs`
  permission), with the error, instead of only in the server's log.
- **The backrooms**: going into a level put you nowhere -- the level's handler stopped on a
  variable used above where it is declared. It now takes you in, and from level 5 on the lights go
  out again as they were meant to.
- **Inferno has its helper robots again**: since the blueprints came (0.10) the helpers mod
  needed them, and inferno's world did not have them, so it left the helpers out without a word.
- **Boats, carts, trade and parcels** no longer stop on a player who left in the same moment:
  what would have been dropped at their feet is not dropped, instead of the whole handler failing.
- **The front's capture points**: their flags and the pole were put up once, at the start, even
  on ground not loaded yet, and never again -- `core.loaded` answers 0 or 1, and 0 is true in Luau.
  They now wait for the ground.
- **The front and the assault** ignore an aim message from a client that is not six numbers; one
  was enough to stop the game for everybody.
- **Mushroom stew** takes the two brown mushrooms and the red one it always listed; it was being
  made from a single brown mushroom.
- **For modders**: `docs/api.d.luau` loads again in an editor (one description had broken out of
  its comment) and now declares `core.ecs`, `craft`, `net`, `render`, `hud`, `register_abm` and
  `register_lbm`, the whole `MapgenStage` and typed event payloads. Every mod in the game
  type-checks clean -- all of them `--!strict` now, the big games included -- and
  `tools/typecheck.sh` checks yours the same way:
  [docs/MODDING.md](docs/MODDING.md#checking-types-toolstypechecksh).
- **For modders**: `require("@self/x")`, Luau's "inside me" -- from an `init.luau` beside it, from
  `a.luau` in `a/`. Write it in an `init.luau` instead of `./x`, which still loads but which an
  editor now reads as the folder above.
- **Two new tests**: `mods_smoke` starts the sandbox and every game and fails on a mod that did not
  load or was switched off; `api_types` fails when a hand-written part of `core` has no type. A third,
  `mods_play`, sends a windowless player into every world who chats, breaks blocks and walks; a
  fourth, `mod_notice`, checks that a switched-off mod is told to the owner and to nobody else.
- **For modders**: `.luaurc` and `.vscode/settings.json` set an editor with the Luau Language
  Server up for the repository -- strict, and `core` typed from `docs/api.d.luau`.
- **Every push is checked** (`.github/workflows/check.yml`): the build with warnings as errors, the
  tests that need no screen, every mod's types and the translations.
- **Demo rooms in the portal lab**, ideas from optozorax's Portal Explorer made of plain pairs:
  a room that leads into itself (`/lab room`), three and five rooms round a corner (`loop3`,
  `loop5`), a booth bigger inside (`booth`).
- **A door seen through a portal shows what is past it**, not the sky behind the room: the
  openings drawn each frame are now the ones covering most of the screen, counting those seen
  through another, instead of the nearest in direct sight (`/lab loop3x`).

## 0.18.0-alpha.1 — 2026-11-18

**Does not play with 0.17 servers** (protocol 125). Worlds are read as they are; a saved platform
game world keeps its old blocks until it is started again with `--fresh`.

- **Item pipes** (mod `pipes`): networks that sort, store and fetch, set up with chips (extractor,
  responder, overflow, terminator, broadcaster, stock keeper...). A request pipe opens a panel with
  a search to ask the network for anything it holds or can make, and an automatic crafting table
  and furnace craft and smelt in chains. Three working demos east of the spawn; the guide is
  [docs/PIPES.md](docs/PIPES.md).
- **Signs** are written on their boards in the world, standing or hanging, at any of eight turns.
- **Your own room**: `/myroom` chooses who may come in (a blacklist or a whitelist) and whether the
  others may look in through the frame; `/myroom leave` takes you back to the spawn.
- **The platform game**: a castle level with lava and a boss, a pole to slide down into the
  castle, breakable bricks, the fire power-up with an aura, a power-up for each player.
- **The arcade shooter**: a hangar and a take-off, eight power-ups, a flying fortress, a second
  level of ten waves and an aircraft carrier at the end; several pilots can play together.
- **Guns in first person** for every species, and **the fox man**, a new add-on species.
- **Português**: the pipes and `/myroom` translated too.

## 0.17.0-alpha.1 — 2026-11-14

**Does not play with 0.16 servers** (protocol 124). Worlds are read as they are; a bag saved before
gets an empty left hand.

- **Torches** have a real model in the hand and go on floors, walls and ceilings. A torch, or any
  block that gives light, held in either hand lights round you as it would put down -- round
  corners, not through walls -- and everybody sees it.
- **The left hand**: a second thing to hold, swapped with H, on the bag's figure and beside the
  hotbar, seen by everybody.
- **Options > Controls**: every key but ESC can be moved, to another key or to the middle and side
  mouse buttons. Mods can add keys of their own there (`core.register_key`).
- **Português**: the game and a README in Brazilian Portuguese.
- **Two new games** behind gates on the plaza: a platform game seen from the side, with power-ups,
  pipes and a bonus room, and an arcade shooter flown from above.
- **Rooms**: portals between rooms of one server built from a frame's menu, rooms started and
  stopped from a file, a room of your own for every player, difficulty and rules in every room.
- **Portal frames** have a colour, can scale or be a window, and belong to whoever built them.
- **Zones**: pieces of a level saved from the world, and levels laid out of them.
- **The lizard man**, an add-on species, and add-on species kept by name on every server.
- The medal swings from its pin; the jetpack flies at the body's size; driving in first person
  only the rider's arms are drawn.

## 0.16.0-alpha.1 — 2026-11-10

**Does not play with 0.15 servers** (protocol 123). Worlds are read as they are; lamps in columns
saved before this version shine in their colour once they are lit again.

- **Cities and highways**: new worlds have cities joined by highways, towns around them and villages
  scattered in the wilderness, with a signpost where two paths cross. Each world chooses its own depth
  and height.
- **Coloured light**: every lamp lights in its own colour.
- **Circuits** (mod `circuits`): alloy wire that carries power without fading, insulated wire in
  sixteen colours, sixteen-signal cables, risers, sixteen logic gates and coloured lamps, all working
  with cinnabar.
- **The runner** (`mobs:runner`): a rare night monster that sprints, climbs walls and dives at you from 7 blocks away.
  Zombies climb too, up to 6 blocks, and climbers catch a ledge when they fall and pull themselves up.
- Monsters killed come apart in red. The bow aims at the crosshair in first person.
- **Human, mole and frog remade**, with hats, medal and the other accessories made to fit each body;
  a cube with two portals replaces the star on cap, top hat and medal.
- **Resolution** works in every display mode, full screen included, without resizing the window: the
  game is scaled to fill it.
- The garden's creatures talk far less often. A furnace finishes the smelting that came due while you
  were away. A floating window keeps its size.
- For admins: `/mute` also stops trading, joining a game, adding territory owners and the letterbox.
  Of two copies of a bag the one that moved most is kept, the other goes to `/oldbags`.

## 0.15.0-alpha.2 — 2026-11-08

- **Video options** (Options, then Video): window, borderless or full screen, resolution, VSync, FPS
  limit, view distance, field of view, shadows, light, portal detail, brightness for the dark, and a
  plain storm sky: the final world's whirling clouds off, for machines they are too much for.
- **A ladybird to ride**: saddle one in the garden and it carries you like a pony, with its own
  walking and running. Ridden out through the little door it grows to your size, tamed: it waits
  saddled where you get off and keeps across restarts.
- The kart of the ending: F gets out of it.
- **Every item has its picture and something to hold**: the guns of the front, the assault and the arena have icons instead of their name in the slot; armour, dyes, the shard and the rest are held as themselves instead of a cube.
- For admins: `/story` sees or sets a player's keys and ending; `/time` now works in every world, not only the sandbox.

## 0.15.0-alpha.1 — 2026-11-08

**Does not play with 0.14 servers** (protocol 120). Worlds are read as they are, but a front world
already saved keeps its old walls round the new doors: delete `front.world` to have them built anew.

- **The front**: the rocket launcher has a glass sight, and held on an enemy vehicle for 1.2 s it
  locks (LOCKING, LOCKED) and its rocket chases the vehicle. The doors to the bases are set into the
  wall, 2 by 3, and seen through properly. Under the gallery's glass floor lies the whole field in
  miniature at 1:32, with the battle on it; nobody on the field can see it. Each base has an airstrip.
- **Portals that scale**: a door-sized opening onto a tiny one shrinks whoever walks through, creatures
  and tumbling boxes too; and **openings that move**, carried along or turned freely any way at all,
  crossed relative to how they go. For mods: `core.portal_scale`, `core.body_scale`, `core.body_size`,
  `core.portal_move`, and `core.portal_window` for a one-way view that nothing crosses.
- **A garden seen huge**, through a little door by the spawn: ants in lanes, ladybirds and butterflies
  at their true size, with their voices.
- **The kart**: a dragon variant for each of the garage's five slots, a garage kept across rooms and
  fitted in the Inferno too, item boxes in the Inferno, and after the ending the kart runs anywhere in
  the sandbox. A camera eased out of loops.
- **Scaffolding** of poles and planks: put up and taken down by robots, climbed by players.
- **A fourth species**, the knight, in the data but switched off for now.
- **Shadows on bodies and models**, and clouds that hold still when you are small.
- **Smaller things**: potions outlast a leave and a restart; the arpg's held buttons repeat the skill,
  and its crypt has its sounds; power-ups and the torch have sounds; rails laid by a mod take their shape;
  a track piece taken back gives the ground back; eclipses drawn on every machine; the illustrated deck
  is complete; `/mute` sees through case, punctuation and quotes; translations aligned.

## 0.14.0-alpha.1 — 2026-11-05

- **Bees**: wild nests among the meadows' flowers and hives of planks fill with honey (a flask takes
  a bottle, food) and honeycomb, help the fields round them grow, and sting whoever robs them without
  smoke. Kept bees: a smoker calms them (a puff of smoke everybody sees), a net catches a wild
  nest's queen, and an apiary takes her with frames to fill faster, a wool wrap for the winter and
  an infuser that makes glow, ember or crystal honey from what is round it; a press works it into
  wax, honey lamps, ember wax for the furnace, amethyst and now and then a diamond.
- **The sky**: meteor showers by night, now and then leaving a meteorite in a crater; the aurora
  over the cold in winter; a rare eclipse that lets the night's creatures out by day (`/sky`).
- **Flying**: a hang glider (held, it opens when you step off a height; you hang prone on its bar)
  and a hot-air balloon (jump to rise with the burner roaring, crouch to come down, up over the
  clouds). Mounting a pony while flying with the jetpack no longer flies the pony.
- **Cameras and screens**: a camera put on a floor, a wall or a ceiling shows live on any screen
  linked to it; right click the screen to take the controls and turn the camera with W A S D, its
  head turning for everybody. A camera that sees somebody powers the cinnabar beside it.
- **A camera that takes photographs**: hold the right button to look through the viewfinder, left
  click to shoot; the photograph is an instant everybody sees as it was taken, kept in an album
  (`/album`) and hung in frames.
- **The village's museum**: its curator takes the first of each fish, ore, gem and find, and
  photographs of rare places, and pays in rubies; the village board keeps a paper of what players
  did there.
- **A passport** of friend servers' stamps, and letters and parcels sent between them.
- **After the ending**: whoever beat l'Ospite finds the worlds' tools in the sandbox -- a rope gun,
  a portal gun and a kart -- in a smaller way.
- A house bigger inside (pocket doors onto halls of their own), a prop hunt round the arena's gong,
  pistons drawn as pistons and reaching two to five cells, cinnabar dust drawn joined the way it
  carries, rain heard.
- Food is eaten with a right click at the air too.
- For mods: `require` (a mod in several files), `core.sound_loop`, `core.body_block`,
  `core.body_glide`, `core.body_balloon`, `core.body_rope`, `core.render.camera`/`screen`/
  `camera_read`/`photo`, `core.render.fx` "streak", "aurora" and "smoke", `core.sky_eclipse`,
  `core.fed_send` with `core:arrived` and `core:fed_message`.
- **Protocol 116**: it does not play with 0.13 servers or clients.

## 0.13.0-alpha.1 — 2026-11-04

- Riding a pony is riding now, not walking dressed as one: it goes where you look and A and D turn
  it, it takes a moment to get going and to stop, it backs up slowly, it walks up a block in its
  stride without slowing down and jumps two, it does not climb ladders or fly. It faces the way it
  goes and turns at its own pace instead of spinning with the mouse, for you and for everybody
  watching; in a world played alone you see it from the saddle too. For mods: `core.body_mount`.
- F1 hides the hands, the hotbar, the crosshair and what the mods draw over the screen.
- Flying high over the clouds no longer leaves you frozen in the air, unable to move.
- A door closed on you while you stand in its doorway no longer holds you: you walk out of it.
- The ruined towers' bricks are a wall of bricks, not one brick drawn on black.
- The swamps' pools are held in on every side, and no tree grows out of one.
- **Protocol 115**: it does not play with 0.12 servers or clients.

## 0.12.0-alpha.1 — 2026-11-03

- How hard the sandbox is: peaceful, easy, normal or hard. Chosen when a world is made ("Monsters"
  on the new world page), in a saved world's Edit page, or in play (`/difficulty`, `/peaceful`, or
  the pause menu's new **World** button); kept across restarts. Peaceful lets no monster out and
  sends those about away, and what only monsters leave is still to be had: a dungeon's spawner,
  quiet now, leaves now and then what its creatures would (bones, flesh, gunpowder, arrows); the
  deep's altar gives its heart and shards without waking the guardian; villages have no sieges.
  Easy halves a creature's blow, how many come out and hunger; hard adds half to each. Servers:
  `--difficulty`, `--peaceful`.
- The world's rules (`/rule`, the World page): keep the bag on death in a survival world, the sun
  moving, the weather changing by itself, hunger. The World page also sets the weather, the hour
  and the season for an admin.
- Goals: 21 things to do in the sandbox, from the first wood and a night in bed to a village, a
  relic, the guardian's heart and every world's key, told with a chime as they are reached and
  listed with hints on `/page goals`.
- Storms: the bolt lights the land, by night too, with a flash and a flicker; under a storm the
  creatures of the dark come out and do not burn.
- Crouched, you no longer walk off an edge: you stop at it and slide along it.
- Creatures: struck and aimed at in their whole model (a guardian at its head); players and
  creatures push each other aside; one chasing you in the sun goes for shade first if there is any.
- The map shows the land as built -- trees, houses, roads, water -- where it has been seen, and
  repaints what is near as it changes; relics and villages are marked on it, as portals were.
- Pressure plates (on under a player or a creature) and spike traps (up while powered, a blow twice
  a second) for cinnabar circuits; doors open for a plate too.
- Ponies, on the grass by day: right click one with a saddle (three leather and an iron ingot) to
  ride it -- faster, a canter on sprint, a higher jump -- and Ctrl (or a right click on the ground)
  to get off. You sit
  astride, feet in the stirrups and hands on the reins, rising with its stride; its legs walk and
  canter under you, seen in first person too.
- Saddle, peat and mushroom stew have their own models in the hand and pictures in the bag.
- Two rare lands in the plains: swamps of mud, pools, reeds and willows over peat (a fuel), and
  groves of giant mushrooms on mycelium with glowcaps under their caps (a light); two brown
  mushrooms and a red make a stew.
- Market stalls: stock one, set the price and the lot, and other players buy from it while you
  are away; the takings wait in its till.
- The Italian translation covers the mods' messages too (villages, weather, waystones, blueprints,
  the worlds' trials), and the English the worlds written in Italian.
- For mods: `core.difficulty`, `core.set_difficulty`, `core.peaceful`, `core.set_peaceful`,
  `core.rule`, `core.set_rule`, `core.day_cycle`, `core.set_day_cycle`, `core.mob_leave`,
  `core.sky_flash`; `core.overcast` on a server darkens the day the creatures read.
- **Protocol 114**: it does not play with 113 servers or clients.
- The test chambers' storage cube is a real box now: it falls, slides, tips over edges, rolls and
  bounces, and lies the way it lands; thrown or knocked it turns over as it goes, and through a
  portal it keeps turning. Cubes knock into each other and stack; you stand on them, and one
  thrown at you knocks you back. Test chamber 14, the steps: two walls too high to climb, a cube
  carried to the foot of each is the way up. Test chamber 15, three cubes: a wall half a node
  higher, reached only from two cubes stacked, and those two only from a third. For mods:
  `core.mob_tumble(id)`, a worker made a rigid box (Jolt), drawn turned as it lies on every client.
- Falling into a floor portal and out of a wall one no longer carries you a node too far: you come
  out inside the wall's opening, where the picture showed you, as far as a body fits.
- A block a mod puts down and turns at once, where the world is not loaded yet, keeps its turn:
  the test chambers' doors sometimes stood sideways, and track pieces could come out unturned.
- Glass is drawn again wherever it was missing -- in the test chambers it was not drawn at all,
  seen directly or through a portal: the renderer lost its shader when the blending changed.
- Between two floor or ceiling portals you keep the way you were heading: only the tilt follows
  the portal (looking down into one, looking up out of the other), and the tipped horizon eases
  back level.
- A ceiling portal takes you when your head reaches it, not your feet: jumping or flying up into
  one, the view no longer goes into the ceiling first. (Walls already went by the head, floors by
  the feet, which reach them first.)
- `tools/portallab.sh`: a scene for checking portals by eye -- glass through a wall and a floor
  opening, a ceiling opening to jump into.
- Coming out of a portal, the view is no longer turned: you look where the crossing sends your
  look, and only a tipped horizon is put back level, eased in and out in a quarter to just over
  half a second. (A kart's camera still levels.)
- Test chambers: a cube carried through the dissolving field no longer stays in your hands; it
  comes apart there, electrified (eaten away with burning blue edges, sparks), and everybody else
  sees it come apart where it was. The cube vent's tube no longer flickers seen from below.
- **Portals between servers built in the world**: a gold ring of `portal:server_frame` (eight
  portal frames round a ruby). An admin's right click opens its menu: its name, the friend
  servers it is available to, and the portals they offer this server, one click to connect. The
  other server takes the link once its portal is offered back; both check first that they hear
  each other, speak a protocol in common and that the holes are the same size. Friend servers
  share it as `portals` (on by default for new friends; add an old one again). A link once made
  lasts through either server, or both, being off, and goes only when an admin lets go on either
  side or a server's signing key changes. Three boxes in the menu do without a check each (the
  other server online, a protocol in common, holes of one size), each with its warning.
- `/friend add` with a name already there replaces that friend: a server whose key changed is
  added again under the same name.
- Test chambers 11-13: the long fall (into a floor portal at the bottom of a pit, out of one in the
  floor going up, onto a ledge), three sentry turrets with contempt to spare (knocked over by a
  thrown cube or lifted from behind), and a dissolving field that closes your portals and
  dissolves what you carry. Trigger zones open doors and portals and wake turrets.
- Parkour: the bounce pad aims its throw at the landing, wherever you touched it.
- Action RPG: you arrive in a hall with the ordinary camera, and the view from above starts at
  its door; the ways home and back face the camera. Armour, helms, gloves, boots and belts fit
  the human, the mole-man and the frog-man.
- Rails climb and go down a step by themselves, from the rails beside them.
- Assault: a tank costs 220 (was 350), and one stuck in a hole is lifted out.
- The mayor of a village on a plaza world says what the village makes of the arches.
- The launcher's text is denser: smaller type, two columns, more on one screen.

## 0.11.0-alpha.1 — 2026-11-01

Protocol 113: it does not play with 0.10 servers or clients (the launcher fetches the version a
server wants). It reads 0.10's worlds.

- **The launcher** (`cnp_launcher`), now what every package opens, in the look of the title
  screen:
  - **Versions**: the one in the package and others downloaded from the releases page, side by
    side; one is the default Play starts. A download runs only if the release's signed
    `release.manifest` lists it and its size and hash match; a version is removed with a second
    click that says how many worlds it made.
  - **Worlds**: played straight from the list; one from another save line asks first, and a
    newer version copies a world into `backups/` before it opens it.
  - **Mods**: everywhere or per world, the game's (read only) and yours; what each needs, what
    it asks for, on and off, removed, and added by dropping a folder or a `.cnpmod` on the window.
  - **Following a server**: a server listed "needs version X" (or refusing this version) sends
    the game back to the launcher, which starts X, fetching it if needed, on that server.
  - The game alone is still there: `cnp_client`, or `AppRun game` / `flatpak run ... game`.
- Your own mods: `~/.cubes-and-portals/mods` (Windows `%APPDATA%\cubes-and-portals\mods`) loads
  in every world's sandbox; a world's own `mods/` and `mods.conf` (`off = a, b`) add mods and turn
  them off there. Servers: `--user-mods DIR`, `--no-mod NAME`.
- Pedestals show what they hold, floating and turning over them (`core.show_item`): the
  chambers' gun, the ruins' shards, the key altar's next key.
- `/giveup`: leave a world's trial; you die and come back on the sandbox outside its gate.
- Chat commands are English (`/journal`, `/giveup`, `/town`, `/pieces`, `/vehicle`), and every
  command is in `docs/COMMANDS.md`.
- A server's status says which protocols it speaks.
- Parkour, the rope: the server is told where it holds and when it is let go, and a swing down is
  no longer a fall. Before, each swing hurt, a few killed, and the respawn left the rope on, so the
  body snapped straight back onto it mid-swing.
- Parkour: the body and the view turn round an inside corner on a wall run, the corner jump may
  come before the corner, and hazard stripes run unbroken from block to block.

## 0.10.0-alpha.2 — 2026-11-01

Protocol 111, as 0.10.0-alpha.1: it plays with its servers and clients and reads its worlds
(their emeralds load as rubies).

- `/time [day|noon|dusk|night|midnight|dawn|HH:MM]` (admin), `/kill [name]` (yourself for anybody,
  somebody else for a moderator) and `/creative on|off`: creative mode, flying without the
  jetpack, no damage, fast digging; free in a world of your own, admin on a server. It works in
  the `--quick` world too, and alchemy loads there again.
- The emerald is now the ruby, everywhere: ore, gem, storage block, the villages' money,
  waystones, boundary stones, loot. Crimson, so it is not mistaken for cinnabar. Worlds saved
  before load their emeralds as rubies.
- The Flatpak updates itself: installed once from the repository
  (`flatpak install --user https://giacomo986.github.io/CubesAndPortals/cubes-and-portals.flatpakref`),
  `flatpak update` brings every new release. The repository is signed and lives on GitHub Pages;
  the releases' `.flatpak` still installs, but one installed from a file is never updated.
- Alpha and beta releases come out marked as pre-releases.
- The documentation and this changelog are in English, each with its Italian twin beside it
  (`<name>.it.md`).
- The title screen's list of saved worlds marks those made by an earlier version: an amber frame
  and the version that made them, or "old version" for one from before worlds kept it (a world's
  new `version` file, written once when it is made).
- Parkour: a run along a wall stopped by a wall across its way (an inside corner) turns onto that
  wall at a jump within 0.4 s (`core.parkour`). The parkour course has two stations more before the
  tower: two rope beams in a row, and a wall run round an inside corner; then two beams round a
  corner, three in an S and three in a U.
- The Inferno: its drops have uses (gold ingots, fire resistance at the still, cinder powder for a
  lighter and ember lanterns, quartz blocks and comparators); basalt fields, fungus forests and ash
  wastes; chests along the fortresses; fireballs set short fires (new event `core:burst`); sounds
  and ash in the air; and a frame lit in the Inferno opens the way back there, with its twin built
  eight times as far out in the world above.
- The Inferno by a survival site is a level of the site's own, apart from the open Inferno: a
  fortress of braziers by d (tunnels, a bridge over lava, a gallery of wraiths, basalt columns, a
  brazier under lava, the dark), the guardian in its hall, and a way back to the start. The
  plaza's heart is always d 1. In a level a frame of obsidian leads nowhere and chests give less.
- Liquids: their surfaces ripple (the wave shaded by its slope, lava slower), and every face of
  them sways a little sideways, full columns too; a corner against a block stays put, so the
  liquid holds to the block with no gap or overlap. Lava is a little
  see-through: what lies under it fades to its colour with depth, nearly gone at eight nodes, and
  far from the eye it is opaque. A liquid's opacity now caps its texture file's alpha (the lavas'
  pictures were opaque whatever the mod said); the lavas are at 130.
- `tools/track.sh --fresh` makes the player its owner: the creative catalogue (C) is open.
- Melons and pumpkins are grown: a slice is a melon seed, a pumpkin four pumpkin seeds; sown on
  soil, a stem grows in four stages as wheat does and, grown, puts a fruit on a free cell beside
  it, one at a time.

## 0.10.0-alpha.1 — 2026-10-31

Protocol 111 (110 the rails, 111 up to 24 mouths a room): it does not play with 0.9's servers,
nor their clients with its own. It reads 0.9.0-alpha.4's worlds; a new world can be sandbox or
survival.

- **Survival** mode (new world menu, `--survival`): no plaza, a random spawn on land, the themed
  worlds behind scattered portals with a difficulty of 1-10 growing with the distance, a level
  for every portal (parkour and backrooms generated; arena, Inferno, front and assault scaled), a
  hidden way out that opens when the level is done, a reward chest on the way back, keys only
  from difficulty 4, the laboratory somewhere at random. Rumours and directions (paid, from the
  mayor) about nearby portals. No creative catalogue and the bag in a grave on death. New APIs
  `core.seed`, `core.plaza`, `core.bag_to_container`, the `core:died` event; `/perm PERMISSION
  nobody`.
- The catalogue (C) asks the `creative` permission (moderator and up; in one's own world the
  owner).
- Carts on rails: curves, slopes up and down, rails powered by cinnabar (stations when off),
  switches. Rails are run both ways and curves look curved; the wheels clatter on the joints.
- Waystones: one a village beside the well, craftable for territories; paying an emerald every
  200 nodes opens a real portal to a stone touched, for five minutes.
- The creative panel shows the backpack, jetpack and armpack again: a carried container refused
  everything worn on the back, the catalogue's squares too.
- Paths between villages made again: a network (each village to its neighbours), soft curves, a
  surface by the land (sandstone, cobbles, gravel, beaten earth) with ragged edges, signposts at
  the ends, milestones with a lantern every 100 blocks. Worlds already explored keep their old
  paths.
- Caravans from villages not visited yet, with their land's goods, along the paths; the merchant
  tells the way aloud and marks it on the map. `/village incoming`.
- Village events: merchant and mule caravans between villages (bought from or escorted), rare
  night sieges with a warning and a reward, a harvest feast at the end of summer with stalls,
  music and fireworks (new `mods/fireworks`). Announcements with the bell and on the board;
  `/village` for admins. `farm:season` carries the days left too.
- The chess table also plays Italian draughts and the mill; the arena's gong starts three-minute
  PvP rounds with a score and a standing. New API `core.body_player`.
- Models in hand and icons for every new item and block that lacked them (chairs in the
  inventory are no longer squares of planks).
- Decoration: stained glass and panes in the sixteen colours, walls, glazed, chequered and stone
  tiles, chairs (you sit on them, and the body does not turn with the camera) and tables of every
  wood, carpets, iron and glass lanterns. You get off a cart with F too. `core.player_clip` takes a
  direction the body stays turned to.
- Railways remade in Blender: real sleepers and rails, arched curves, slopes on embankments,
  powered rails that light up, switches with a lever; a real mine cart; the player climbs in over
  the edge and rides seated; in first person the cart and the hands on its edges are seen, and the
  cart keeps to the rails' direction when the view turns. A player now also sees on themselves the
  pose and what they wear for a server's mod (the OwnPose message).
- Blueprints: copy a building, trace it as a ghost, have it built by hand, by the village's
  builder or by a robot. New APIs: `core.held_id`, `core.held_set_id`, `id` in `core.give_item`,
  `core.ghost_cell`, `core.ghost_clear`, `core.node_colour`.
- Village errands: six kinds, a board beside the well, paid by the treasury, a discount from the
  merchant after five.
- Breeding: dyed sheep (coloured wool), milk (cheese and cake; the bucket stays), troughs that
  make a pen, the robot's "Mind the animals" order. New APIs: `core.mob_kind`, `mob_love`,
  `mob_keep`, `mob_shear_now`, `mob_become`, `mob_voice`; `core:used_mob` on animals too.
- Fishing by water: perch, carp, trout, cod, eels, tuna and a rare goldfish; all are cooked and
  the frog fisher buys them.
- Alchemy: a still, flasks and five potions (night sight, swiftness, stoneskin, mending, haste,
  water breathing). You drown: fifteen seconds of air under water, then health is lost. New APIs:
  `core.night_sight`, and a source for `core.player_factors`, so different mods' effects add up.
- The Hollows under the bedrock: glowing caverns, lava, crystals, lurkers and a guardian. The
  world now holds blocks down to y -64.
- A chunk under the player arrives only after the one above it: no more caverns seen from above
  through ground not arrived yet.
- Rare structures with a riddle: desert temples, wrecks, sunken ruins.
- The compass that points home and the map that fills as you explore.
- Portals no longer have a maximum a world: the server keeps active the 32 nearest the players.
  Portal frames no longer stop at 16.
- The boat rocks on the waves. Boat and cart have an icon.
- Stone bricks are made with smooth stone: the old recipe was the bricks'.
- The sandbox has weather: rain, snow on the tundra and the peaks, storms with lightning and
  thunder. Rain waters the fields.
- Seasons: leaves that change colour, fields still in winter without lamps, snow everywhere in
  winter. Merchants double food in winter and wood in autumn.
- Boats: five planks, right click on water to get in, on a bank to get out. They go at twice
  swimming speed, steer with A and D, dodge creatures, bounce off each other and the oars are heard.

## 0.9.0-alpha.4 — 2026-10-27

Protocol 109, like 0.9.0-alpha.2: it plays with its servers and reads its worlds. 0.9.0-alpha.3
did not come out: the macOS package would not build.

- Whoever keeps a server has a full administration: roles, bans, kick, mute, an access list, a
  console, RCON, scheduled restarts, maintenance, a message of the day, rules to accept, block
  rollback, backups and webhooks. The manual is [docs/ADMIN.md](docs/ADMIN.md).
- Friend servers share bans, presence, chat and the backpack: whoever goes through a portal to a
  friend carries the same backpack.
- The Multiplayer list shows each server's players, version and message of the day.
- The title says when a newer alpha is on GitHub.
- The README is in English too.

## 0.9.0-alpha.2 — 2026-10-26

Protocol 109, like 0.9.0-alpha.1: it plays with its servers and reads its worlds.

- The game speaks Italian and English: Options, Language picks the language (at first the
  system's). A new language is a file in `assets/lang/`.
- In Multiplayer the account is the server's: you pick the server, then a name and password for it.
- In the assault's escape the bots aboard shoot at the traps at the right moment.
- The spawn's plaza is quiet: no more blinking lamp nor beacons lighting in turn.
- The packages no longer hold third-party models, and are built from a clone of the repository;
  the code is public, under the MIT licence, and the models' Blender sources are in
  `assets/blender/`.

## 0.9.0-alpha.1 — 2026-10-25

Protocol 109: it does not play with 0.8.0-alpha.1's servers. It reads its worlds.

- Online, in worlds with many soldiers (the assault, the front), soldiers and players no longer
  jump from one place to another: bodies travel in small packets, so a lost packet stops a few for
  a moment; whoever leaves the view disappears at once instead of standing still; up to 96 are seen.
- The server writes in its log when it does not keep up, and why.

## 0.8.0-alpha.1 — 2026-10-25

Protocol 108: it does not play with 0.7.0-alpha.5's servers. It reads its worlds.

- A new world, **the assault**, played together against Basoalth (from the sandbox's plaza, at
  90.5 21 76.5): four fortresses to take one after another, credits and a shop, allies coming out
  of the barracks, builders who repair, put ladders on the walls and nests of sandbags, bots that
  blow up the fortress's gate; the core's hall with its pylons; Basoalth growing into a giant, the
  floor collapsing and the escape by jeep through a lava tunnel with turns, rises and falls,
  valves, boulders and tanks to hit to slow him down.
- The assault's valley: a red sky with clouds in turning vortices, tornadoes that suck in and
  throw away, a chain of volcanoes with lava flows, a lava river with a bridge and islets.
- Whoever dies comes back with every weapon and full ammunition.
- In machines: steps have longer ramps and are climbed without stopping (in every world); as a
  passenger you shoot with your own weapon and 1-9 picks it; seated you sit with the weapon, at a
  turret with your hands on the weapon, turned where you look.
- Machines and objectives no longer disappear when many soldiers are about.
- Behind glass you see what is there (before, bodies passed in front of it); the clouds are no
  longer dotted.
- Karts: drifting with Ctrl, tyre marks on the road, the nitro's flames, and a garage to make your
  own kart.
- The ruins: a town, three zones, classes and items with properties; barrels, crates and urns to
  break; spells and blows with new effects.
- Parkour: the rope goes where the crosshair is, in third person too.
- Bag and creative with smaller squares and the bar below; a catalogue chest.
- The illustrated deck of cards has new cards of coins, cups and swords.
- Footsteps are quieter.

## 0.7.0-alpha.5 — 2026-10-18

Protocol 100: it does not play with 0.7.0-alpha.4's servers. It reads its worlds.

- You enter the front from a gallery on the ridge, halfway between the bases and high over the
  field, with a window to watch the battle from. Two portals, a red one and a blue one, lead into
  the base's bunker: the one you cross picks the team. From the bunker you go back to the gallery.
- The bots' battle starts even if there is only somebody watching from the gallery.
- Machines are solid: two machines collide instead of passing through each other, whoever is on
  foot does not get into the hull, climbs on it and is carried.
- Whoever drives sees the machine move at once, without waiting for the server: the client
  simulates it and lines it up with the server's.
- Soldiers at fixed weapons (anti-aircraft gun, machine gun, mortar) look where the weapon points.
- Fixed a server crash when two machines were born at the same instant.
- The illustrated deck of cards has the 2, the 3 and the 4 of coins too.

## 0.7.0-alpha.4 — 2026-10-18

Protocol 99, like 0.7.0-alpha.3: it plays with its servers and reads its worlds.

- At the front you aim: with the right button the weapon comes up to the middle of the view, the
  shots go where you look and you walk slowly. A new sniper rifle with a scope. From the hip the
  shots spread. Weapons are seen held, pointed, fired and reloaded from outside too.
- In third person the shots go where the crosshair is, even with a soldier or a machine in front;
  going from first to third person and back the crosshair stays on the same point.
- The bot soldiers are more within reach: they see only ahead, wait a moment before firing, fire
  less accurate bursts and do less damage. They fight in four ways (the sentry with the sniper
  rifle, the assaulter with the machine gun, the careful one who takes cover, the anti-tank one
  with the rocket launcher), keep their weapon while it has rounds and it is seen in their hands.
- Bots use the machines: they drive jeeps and tanks, fly the helicopter, the plane and the
  bomber, take nests, mortars, howitzers and anti-aircraft guns, and get into machines their
  comrades drive, players too.
- New machines: the bomber (a row of six bombs, with the point of impact marked, and a turret on
  its back) and the anti-aircraft gun, which locks on to helicopters and planes and launches
  missiles that chase them.
- In machines: F puts you in the nearest free seat (from behind the jeep you get in at the back)
  and 1-9 change seat without changing the weapon in hand. The machines' windows are transparent.
- Glass panes are transparent.
- The front will be the prize of whoever beats the Host in the laboratory; for now it stays open to
  everybody.

## 0.7.0-alpha.3 — 2026-10-18

Protocol 99: it does not play with 0.7.0-alpha.2's servers.

- A new world, the front: a battlefield between a red base and a blue one, with three points to
  capture (farm, village, bunker on the hill) and 150 tickets a team. You enter by the bunker door
  between the sandbags on the plaza. Bot soldiers fill the teams up to 8.
- At the front: automatic rifle and machine gun, pistol, grenades and rocket launcher. Explosions
  dig the ground and bring down what is left hanging.
- Machines: four-seat jeeps with a machine gun, tanks that climb steps and break through walls,
  helicopters with rockets, planes with machine guns and bombs, machine-gun nests, mortars and
  howitzers that fire where the crosshair points. You get in and out with F, 1-9 change seat, the
  mouse aims and steers what flies. A destroyed machine burns, sheds its parts and sinks.
- Seated in a machine the body stays fixed to it; at the jeep's wheel the hands are on the wheel,
  and in first person only the arms are seen.
- Cards: cards played, taken, drawn and dealt fly onto the table one at a time; the cursor on a
  played card lifts it and says who played it.
- Fixed: after getting out of a machine or dying in it, the server could stop accepting movement
  (grenades that did not leave, shots that did not arrive).

## 0.7.0-alpha.2 — 2026-10-17

Protocol 97: it does not play with 0.7.0-alpha.1's servers.

- Multiplayer: the other players and the creatures move smoothly, no longer in jerks, sliding from
  one position received to the next.
- Multiplayer: whoever flies is seen flying (no longer walking when flying low).
- Flying: the body leans in the direction it flies and glides when let go.
- Track: icons for the jetpack and the timer's tools.
- Cards: the suit of clubs, the back and the ace of coins illustrated.

## 0.7.0-alpha.1 — 2026-10-17

Protocol 96: it does not play with 0.6.0-alpha.2's servers.

- Character: besides the robot, a human, a mole man and a frog man, each with three styles (short
  hair, long hair, beard; miner's lamp, goggles, glasses; spots, crown, water lily), the three
  colours and the accessories from before. The robot's skeleton and clips, arms of their own in
  first person. The accessories are remade to fit each species (the frog wears the cap
  backwards); an accessory on the head takes the place of the lamp, crown or lily.
- Karts: backpack, armour and the thing in hand are on the driver, no longer on the kart (the
  jetpack ended up on the head and in first person covered the view).
- Karts: you get out with F, no longer with the right button, which made you get out by mistake.
- Characters sculpted in Blender: the human, mole and frog are continuous smooth surfaces (no
  longer glued primitives) that bend at elbows and knees; the hair covers the nape. Medal and the
  scarf's ends swing only forward, without going into the chest.
- Tools: pickaxe, axe, shovel, sword and hoe in wood, stone, iron, gold and diamond, each with its
  own shape; they wear with use.
- Armpack: a metal backpack with two jointed arms, a tool in each claw; it digs with the best of
  hand and arms and adds up the swords.
- Villages: every worker takes the best tool of their trade from the chests, the crafter makes
  iron tools, and iron and diamond ones are bought.
- Track editor: B (or the "pick from afar" button) picks from afar; instead of the hotbar a grid
  with every piece, click to try one, W to keep it. A/D no longer jam when removing banked curves
  and walls, which used to stay placed.
- Track pieces: they are placed in the ground too, which is taken away (and 3 blocks over the
  road); only another piece stops them.
- Jetpack: the sound is much lower and rises a little while moving.
- ARPG: the arrival room is safe, creatures stay out; W A S D interrupt walking by click.

## 0.6.0-alpha.2 — 2026-10-14

Plays with 0.6.0-alpha.1's servers (protocol 93); saved worlds are read.

- Track: power-up boxes after every finish line, as in kart games: boost, triple boost, banana,
  shell, homing shell, ink, star, lightning. Two are kept.
- Track editor (in /pezzi): right click on a piece offers those that fit the open end, Undo removes
  the last one, Close circuit closes the circuit by itself, level first. Pieces in hand and on the
  ground are seen in miniature.
- Track: the boxes' tool, the creative panel and the jetpack to fly over it.
- Track: loops twice as tall; the kart no longer trips coming out of loops.
- Light against the dark: F8 shows where creatures come out, robots light them up, an anchor keeps
  them at work.
- Helpers: a quarry with its staircase to get out, and Close on the program's panel.
- Portals: between rooms of the same server no ticket, and an expired ticket is renewed instead of
  refused.

## 0.6.0-alpha.1 — 2026-10-12

Does not play with 0.5's servers (protocol 93); saved worlds are still read.

- The robot is customised: Robot, in the start menu or in pause, picks a primary, secondary and
  accent colour (16 colours) and an accessory on the head (cap, top hat, headphones) and one at the
  neck (scarf, bow tie, medal), with the robot turning beside it. The other players see it, also
  when it is changed mid-game.
- New light: true darkness, soft light, lamps lighting the faces turned to them, sun and moon with
  shadows. The light from before stays in the options (Light: classic), and shadows can be lowered
  or turned off.
- Full screen: F11 or in the options.
- Cards: at the table the robot sits and holds the cards in its hand.

## 0.5.0-alpha.1 — 2026-10-11

Does not play with 0.4's servers (protocol 91); saved worlds are still read, and the zones already
generated keep the ground they had.

- World: oceans, seas, beaches, rivers, high lakes and gorges, with bridges where the paths cross
  them; underground abandoned mines and crypts.
- The worlds' ways out are sealed in red until that world is won; the arches on the plaza lead to
  each world's way out.
- The Inferno loads the sandbox's game mods: what you carry in the bag counts there too; hunger,
  experience and keys are the same in every room.
- Track: a new track with three loops, the camera following the kart in the loops, and no green
  flash crossing the Inferno.
- The Inferno track: an extra obsidian frame removed from the exit portal; getting off and back on
  the kart in the Inferno you come back to the track drawn right, and the chosen view stays.
- Chess: eight variants. Parkour: always running, and you grab ledges.
- A new world starts in about 25 seconds (it was 80), with a bar on the title.

## 0.4.0-alpha.1 — 2026-10-10

The first alpha handed out.

- Packages: Linux (tarball, AppImage, Flatpak), Windows (zip), macOS (`.dmg`, never tried on a Mac).
- The version is written in the bottom right corner of the menu: give it when reporting a bug.
- On Windows: no stack dump on a crash, and going back to the menu the password has to be typed
  again.
