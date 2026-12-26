# Lisandra's cemetery

*[Leggi in italiano](README.it.md) · [Leia em português](README.pt.md)*

The cursed bride's world (`docs/SPOSI_E_ORCO.it.md`, in Italian): a cemetery under a violet night that
never ends. One mod, `mods/cimitero`: `layout.luau` the place, `monsters.luau` the dead, `stile.luau`
the fight's degree, `duello.luau` the player's moves, `lottatori.luau` how the skeletons fight,
`regia.luau` the camera and the keys, `anime.luau` the gravedigger and the first mission, `hud.luau` the screen.

## Getting there

Its gate is on the plaza, at 90.5 21 41.5: dark stone between two tombstones. Or
`tools/cimitero.sh`, a sandbox with the portal in front of the spawn.

You arrive in a **crypt**, in first person. On its altar lies a gravedigger's **shovel**; stairs
lead up, and past the door the camera leaves your eyes and becomes a stage's.

Out of the crypt the camera leaves the eyes and rises behind the shoulders in one move; going back in it does the opposite.

## Fighting

From there it is a third person action game: the camera picks each place's shot, and the mouse turns it
anywhere: from then on it stays where it was put. The mouse is kept in the window (Esc frees it).

| Keys | Move |
|---|---|
| WASD | move, as the camera sees it |
| mouse | turn the camera |
| Left click | three blows in a row, on the ground and in the air; W, S, A, D held meanwhile change them (below) |
| Shift held, X | aim at an enemy, switch to another |
| Aim + W + click | thrust, breaks a guard |
| Aim + S + click | launcher (held: you rise with them) |
| In the air, S + click | the death knell, straight down |
| Space | jump, double jump, a bounce off an enemy's head |
| Ctrl | a dash the way the key is held, in the air too (once a leap); it keeps nobody safe, the dodge does |
| Aim + A, D or S + space | dodge: in the nick of time it is worth style |
| Right click held | lights thrown from afar |
| G | taunt |
| C, with W, S, A, D | the demon's glove, for who has found it (below) |

The first blow is always the same; the key held while you go on says what the second and the third are, and they mix.
A key pressed just after the click still counts. A run unlike the last three is worth more style.

| Key | Ground, 2nd | Ground, 3rd | Air, 2nd | Air, 3rd |
|---|---|---|---|---|
| none | backhand | stonebreaker, pushes back | whirl, all round | plumb, nails it to the ground |
| W | flurry, four stabs | thrust, breaks a guard | arrow, carries it along | comet, hurls it at the others |
| S | sweep, knocks them down | launcher | death knell | death knell |
| A, D | spin, moving sideways | half moon, throws them off | wheel, four cuts | relaunch, up again both of you (once a leap) |

In the air the first blow is a plain cut and a fourth click is the death knell. While you strike you hang there, and so
does the enemy. After the relaunch the run starts over.

**The weapons come one at a time.**

* **The shovel**, from the start: slow blows. A swing, a backhand and "bury", which breaks a guard; with W a thrust that breaks it
  too and pushes back; with S a scoop that launches. In the air only a crash down. Sharpened by the gravedigger, a third more
  damage. Where the **earth is freshly turned** the shovel digs: there is something under it: six heaps as long as a grave,
  each with a shovel standing in it and a lit lantern (`tools/make_tumulo.py`).
* **La Promessa** (The Promise), the sword of the table above: two stone hands hold it at the lady's feet, halfway up the avenue,
  and they open when two souls are at peace.
* **The demon's glove**, on the cathedral's altar.
* **Lisandra's scythe**, the last: wide, it takes everybody around. Reaping, second crop and "full moon", a whole turn that throws them
  up; with W the harvest, which hooks from afar and pulls in; with S the sheaf, which lifts the whole group. In the air the black wing
  and, crashing down, the last hour.

**The demon's glove** goes on the left hand as soon as it is picked up. To take it off, or put it on again: glove in
hand and right click. The places are `L.SPADA` and `L.GUANTO` in `layout.luau`.
Its blows are none of the run's three: they go in between, or after
the last, and the run goes on.
The glove is fitted to each body: `tools/make_guanto.py` makes them all again from the shape of their hands.

| C with | On the ground | In the air |
|---|---|---|
| nothing, far from everyone | grab: a hand of light pulls the enemy to you; one too heavy pulls you to it | grab, and the run in the air starts over (once a leap) |
| nothing, close | smash: up over your head and down on the ground; one too heavy is shoved | meteor: down with it under you |
| W | shove: hurls it at the others | shove |
| S | hook: up, both of you | meteor |
| A, D | whip: round into the others, and let go | whip |

At most two enemies attack at once, one after the other, and never from outside the picture; a red glint tells
a blow. The squire's lid stops everything from the front but the thrust and the death knell. Whoever falls gets
up at the last of three places reached: the crypt's door, the lady, the cathedral.

## What is there

* The avenue of cypresses, the square with the veiled lady, four mausoleums, the **gravedigger's** hut
  (left of the avenue), the cathedral with its ossuary and flooded crypt; round them, graves for ever.
* **The dead**: the skeleton in its burial suit and the squire with a coffin's lid, everywhere in the
  dark; spectres, which come through walls, among the mausoleums and in the church; gargoyles, down from
  the towers on whoever comes to the great door; the **stone brides**, who walk only while nobody looks.
* **The degree**: fighting without being hit raises it, from D to SSS. The violet bar is the scythe's
  hunger: full, the next blow hurts everything round you.
* **Lumini**, the coin the dead leave: the gravedigger sells ointment (10) and a sharpened shovel (25).
* **The swapped tombstones**, the first mission: four souls under the wrong stone. Right click to talk,
  lead them to their own, and fight well there (C or better) for the brazier to light.

No building here, and digging only where the earth is freshly turned. `/cimitero becchino | anima N | lapide N | lisandra N | anello | borgo N | duomo N | celebrante N | spada | guanto | falce | allagata | nemici | capo` (admin).

## The Novelli

A skeleton bride and groom who waltz among the graves (`novelli.luau`). The first time they come alone, on the avenue. For
two beats the one with its back to you is open (a golden glow between its shoulders); on the third they turn, blades glance
off, and the back is the other's. When he dips her, the third beat throws her at you heel first: dodge, and until she is
back both are open. A thrust on the first beat (the ring on the ground) parts them. One brought to its knee stays there
a little over three seconds: bring down the other and they finish their turn, bow and crumble together, for more lumini;
else the one that is left picks up the other's arm and fights with it. `/cimitero novelli` (admin) calls them there.

## The other companies

Each has a challenge of its own (`compagnia.luau` is what they share). The first time one is met alone, then with the one that
makes it harder. Nobody out of the frame strikes, and a red glint announces every blow.

* **The Prefiche** (among the mausoleums): three veiled mourners tied by a handkerchief. While they weep the dead around get up
  again. Struck as all three breathe in, they choke; with the handkerchief cut they scatter.
* **The Portatori** (with them): four headless gravediggers and a coffin. They stamp twice and charge. Each that falls tilts it; the
  lid is a trampoline; dropped, it opens, unless all four go down quickly.
* **The Cerimoniere** (cathedral), of wax: lit he is soft and holds the blade. Five lights put him out: hard, he breaks, and is
  shorter each time. A white flame means a spray of wax.
* **The Campanaro** (with him): hangs from a rope, reached with the second leap. His toll is to be jumped. With the rope cut he
  can do nothing on the ground, until he finds another.
* **The Velo** (crypt): settles on the dead and makes them quick, with a parry for every blow. The lift tears it off. On you, dodge.

`/cimitero prefiche | portatori | cerimoniere | campanaro | velo` (admin) calls them there.

## The bell tower and the wedding court

Left of the great door the bell tower can be climbed: a stair along its walls, coloured windows, and the bronze bell at the top.
Strike it, or right click it, and it rings all over the cemetery; behind the altar a door opens (once for all in that world).
Past it lies the **court** where the wedding was to be: a round floor of marble petals ringed by candles, tombstones for guests,
the tables still laid, the arch of black roses. Three carved stones, at the foot of the tower, in the flooded crypt and by the court,
tell what happened.

## Lisandra

The first boss (`lisandra.luau`; `nozze.luau` on the player's machine, `volti.luau` for her face). She is not killed: she is
**set free**. Nine souls turn round her, and they are the only sign of how it is going. The bars close, the camera keeps both in the picture.

1. **The bride** (nine souls to six). Two sweeps to be jumped; the scythe thrown and coming back, which a blow in time strikes
   back into her; and into her veil, to come down from beside you with a blow that leaves the blade stuck in the floor.
2. **The dance** (six to three). Rings on the ground, to jump; a chain that hooks and pulls into her waltz; thorns where the bouquet's
   petals fall; and the guests get up, two at a time.
3. **The scythe alone** (three to none). It tears itself from her hands and leaves her hung in chains, weeping. It chops and stays
   stuck, or crosses the court level with the ground: a blow in time brings it down.

She parries who strikes without a pause. The thrust, as she draws back, brings her to one knee. Whoever falls starts again from the time
reached. At the end she asks who she was: the name is told by the seamstress's soul, in the first mission. A wrong one wakes the scythe;
the right one calms her, and brings Death with the hourglass. From then on she waits under the arch and can be talked to.

`/cimitero lisandra 1 | 2 | 3 | 4` (admin): each of the three times, and the question. `/cimitero capo` starts everything over.

### The ground in red

All through the fight Lisandra marks red areas on the ground (`zone.luau`; `rosso.luau` on a player's machine): a brighter red fills them, and
when they are full what was announced comes up. Thorns under whoever stands still; strips where she cuts the air from afar and where the scythe
is stuck; and the rose of the floor, four petals and then the other four, which always comes when she loses the first soul. Red too are the
way of the thrown scythe and the place where it comes down by itself.

### The veil

In the flooded crypt, at the far end of the water by the stone (`velo_sposa.luau`): it is for Tobia, at the end of the chase, which is still to
be made. `/cimitero allagata` (admin) goes there.

### The missions on the screen

On the left there is always the next thing to do, with the others already begun (`missioni.luau`, the same in both worlds; what there is comes
from `elenco.luau`). J opens the list.

### With other players

A conversation of the story is heard by whoever is close as well (within 9 nodes of who speaks): the same lines and the same
answers on their screen, with the name of who is choosing. What comes of it, a thing or a step of the story, goes to everybody who
was there. Whoever began it turns the lines, a little slower than alone; if they give no answer for 15 seconds anybody may, and if
they walk off the conversation passes to whoever is nearest. Who comes up halfway joins from there. The steps of the two worlds
(`core.storage`) are the whole server's, those who were not there included (`talk.luau`, the same in both worlds).

### The signs over their heads

A golden exclamation mark is over whoever has a new mission to give, a question mark over whoever the one under way is waiting for
(`mods/marks`; each character's own file says when, through `segni.luau`, the same in both worlds).

## The ring and the Celebrant

Once calm, Lisandra asks for the ring: Dario, the best man, keeps it, in Tobia's world (`games/wasteland`). Brought back, it makes her
remember who struck her down, and every candle in the cathedral lights up. There the **Celebrant** says mass (`celebrante.luau`): wax and black
vestments, three times a man's height. Twelve candles go round his head and are the only sign of how it is going. Lisandra fights
beside you: nobody can hurt her, she reaps the choristers you throw in the air and strikes him when he is on his knees.

1. **The mass backwards** (twelve candles to eight). He reads a vow from the end to the beginning, its letters go round him and blades
   glance off. What breaks it is the fight's degree, his own flames sent back, and choristers silenced. The censer is to be jumped,
   the falling wax dodged.
2. **The procession** (eight to four). He runs down the nave and brings the columns down; at the end of it he is stuck. From above blows
   count double. The censer swings wide: stay under it, or over it.
3. **The blessing upside down** (the last four). He turns the church over and it is fought on the vaults. At the last candle he reads the last vow.

Whoever falls starts again from the time reached. At the end Lisandra gives her scythe and the cemetery's key.

`/cimitero anello` (admin) puts the ring in the bag and leads to her; `/cimitero celebrante 1 | 2 | 3` starts the fight from each of
the three times; `/cimitero falce` gives the scythe.

## The Village That Stands Still

Between the ring and the cathedral there is Lisandra's village (`borgo.luau`, `vuoto.luau`; the place is `L.BORGO` in `layout.luau`): torn
off its hill, in pieces in the void, stopped at seven past eleven by the first crack: all that happened there, her
answer too, happened with the clock already still. Until that minute passes, the Celebrante's
candles do not burn down. One goes in by the arch at the end of the court, a portal the village is seen through (`archi.luau`), and back by the one where one arrives. Whoever
falls is put back on the last stone; an enemy knocked over the edge is beaten.

The shops, the priest's house and the bride's house each have their own, two companies and no more. When those are beaten the stones make a
bridge to the square: three more, then the lever under the tower starts the clock, and in the cathedral the mass begins.

- **The Shade** (`ombra.luau`) is ink: the blade goes through. A second later it gives your blow again, from where you gave it, and only
  then is it there. Step away and take it from behind; its blow hurts the other enemies too, twice as much.
- **The Stained Glass** (`vetrata.luau`) lays three lights. Red: blows count double, given and taken. Blue: nothing weighs. Gold: heals
  anybody. It breaks only when struck from inside a light, and that is where it shuts them.
- **The Clockmaker** (`orologiaio.luau`) leaves bubbles of slow time, and goes back three seconds when he is about to fall. While he winds
  up, the gold part of the dial is the moment: struck there, time stops for everybody but you, and what you give him lands all at once
  when it goes on.

Five **memories** of that day are lived again where they happened. Three souls still have something to do:

1. **Don Celso**, the true priest, shut in the wax: three pages of the rite on the rocks around. The Celebrante's vows start out cracked.
2. **Ada**, the postwoman: four letters, one at a time, each with a clue to the right box. Afterwards the last is to be read to Lisandra.
3. **The notary**: once the five memories are seen, put them in order. Two more hearts.

`/cimitero borgo 1 | 2 | 3` (admin): from the start; with the bridge there; with the square already quiet. `/cimitero ombra | vetrata | orologiaio` calls them up there.

## The Celebrante's cathedral

Once the minute has passed the Celebrante flees, and takes a church with him, larger than the cemetery's (`L.DUOMO` in `layout.luau`, 47 blocks wide,
90 long, 43 high). One goes there by an arch in the old one's side aisle (`archi.luau`, `duomo.luau`; `gloria.luau` draws what moves). The way hangs in the void, and
whoever falls is back on the last stone:

1. candles as big as rocks, under a rain of wax marked in red; then the first **seal**, the ears;
2. a bridge that four censers cross; then the second, the eyes;
3. panes of glass that hold for a second; then the third, the mouth, which opens the doors.

Each seal has two companies on guard, and breaks only when nobody is left.

The fight has three parts, and in each there is something else to be struck first (`punti.luau`), with a thread of light to whom it serves:

| Part | To be struck | What happens | Great blow |
|---|---|---|---|
| The mass | the desks with the books read backwards | the vow breaks | the litany: bands of fire in turns, all down the nave |
| The procession | three anchors, which he runs down too | the great bell falls on him | the great censer, three times down the nave |
| The blessing, with the church turned over | three hearts of wax, in time | the sun comes down on him | everything burns, but the circle Lisandra opens |

Where the floor is red, the blow lands. At the top is how much of him is left: twelve candles, golden while something covers him, with what it is.
The choir is Lisandra's to see to, all over the church. Between the second part and the third the Celebrante tears up the floor and turns the church
over: the camera goes round with it, and one falls in earnest onto the vaults (`rovescio.luau`).

In the end Death comes back, and Lisandra may not leave: why, it does not say.

`/cimitero duomo 1 | 2 | 3 | 4` (admin): from the first candle, the bridge, the panes, with the doors open. `/cimitero celebrante 1 | 2 | 3`: the fight.

## Missing

The other four missions, and Tobia in his world.

**So many and no more.** The enemies are counted (`conta.luau`): whoever is beaten never comes back, not even when the game
is opened again; whoever is left alive is found again. `/cimitero nemici` says how many are left and brings them all back.
