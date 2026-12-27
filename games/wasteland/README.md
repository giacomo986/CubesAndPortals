# Tobia's wasteland

*[Leggi in italiano](README.it.md) · [Leia em português](README.pt.md)*

The cursed groom's world (`docs/SPOSI_E_ORCO.it.md`, in Italian): a desert under a sandstorm, a road
half buried running north. One mod, `mods/wasteland`: `layout.luau` the place, `predoni.luau` the
raiders, `invitati.luau` the mechanic, the corrupted and the first mission,
`buggy.luau` the buggy, `inseguimento.luau` and `corsa.luau` the chase (the server's half and the screen's), `tobia.luau` him in the
little church, `hud.luau` the screen.

## Getting there

Its gate is on the plaza, at 90.5 21 26.5: scrap iron and tyres. Or `tools/wasteland.sh`, a sandbox
with the portal in front of the spawn.

## What is there, along the road

* The **mechanic's** overturned plane (z 74, on the left), the filling station (128), the caravan's bus
  under a dune (172), four wrecks (206 to 292), the **raiders' fort** (330), the little
  church (440) and, from 500 on, the wide road; on the left past the church, the Moltiplicati's old race track. Round them dunes, red canyons, wrecks, bones, telegraph poles.
* **The Moltiplicati**: raiders, all the same man. They are alive: at a quarter of their health they
  drop their scrap and run.
* **The corrupted**: the caravan's passengers the fracture has spoilt for good. Not saved, but put an end to.
* **Scrap**, the coin: the mechanic patches you up (10) and sells spanners (6).
* **The passenger list**, the first mission: the list is at the back of the bus (right click); each of them
  repeats one sentence, and the right name unmasks them. The wrong one calls two raiders. With all four
  done, the mechanic has the **buggy** ready.

No digging or building here.
`/wasteland meccanico | autobus | ospite N | forte | chiesa | buggy | pesa N | tobia | arpione N | autodromo N | velo | chiesetta | spurgo | fila | palo | tamburino | trainati | casellante | catena | rottami | nemici | capo` (admin).

## The companies of the road

Six enemies, each with a challenge of its own (`banda.luau` is what they share, `incontri.luau` where they are met). The first of each
two comes alone the first time, then with the one that makes it harder. The living surrender, the corrupted are put an end to; all leave
scrap.

* **Lo Spurgo** (the buried road, corrupted) spits oil where you stand. On an old pool he slips too, and that is when to strike. The
  spanner struck on the ground (right click) makes a spark. Ended without fire he leaves a **can** to pour.
* **La Fila** (the buried road, corrupted): bus seats that walk. It comes apart from the tail; a seat struck out of turn leaps to the
  front and makes it faster. The stop button is on the last (right click). Fire takes what it touches.
* **Il Palo** (the fort, alive): a patch of sun crosses the sand, stops on you, and the shot follows. In the shade it finds nothing. Two
  cables of three cut, and it comes down. With no companions left the lookout surrenders.
* **Il Tamburino** (the fort, alive): while the drums go the Moltiplicati strike all together, on the beat. Silenced, they are lost.
* **I Trainati** (the open road, alive): two motorcycles and a taut chain, each ridden on its own. On foot: the red lane says where they pass; crouch, jump, or put a post in between. Every two charges they circle you with the chain low (jump), then catch their breath: that is when to strike. In the buggy they come alongside and pull the chain across: ram them or use the harpoon.
* **Il Casellante** (the open road, corrupted): a low bar to jump, a high one to duck, green to go by. The metal feels nothing: pay (a
  piece of scrap, right click) and the window opens. A chain round its legs opens it too.

One raider in three, and Mirella, has a **chain** (`frusta.luau`, `catene.luau`): it drags along the ground, they stop three steps off, whirl it
over their head and bring it down along the red strip. To the side it touches nobody, and while they gather it up they are open. At a quarter of their
health raiders give up and run: they count as beaten already, their scrap is already yours, there is nothing more to do. `/wasteland catena` brings two.

In the buggy the mouse turns the camera all the way round; left alone, after a couple of seconds it goes back behind. The harpoon takes whoever is nearest
the crosshair while one aims, and otherwise whoever is nearest to where the buggy points.

## The weighbridge: Tobia, first met

Between the fort and the little church, left of the road, an elegant gentleman is weighing himself. He is after a spare wheel and does not say
his name. He cannot be hurt; what happens to him is seen here whole, before anybody chases him:

| | |
|---|---|
| The first blow | while he talks a raider clubs him from behind. He laughs, and there is one more of him |
| One more | other raiders run to strike **him**, to become more. Every blow, yours too, makes two or three copies that go for whoever is there, you or the raiders (a hug or a leap; the red on the ground is always for you, though a raider may end up in it). There is room for twenty and crumbles after a while. And it lights a lamp of the weighbridge: that is his laugh, which goes down by itself. Stop the raiders |
| The flamethrower | a raider burns him and all there is that way: as long as it lasts, a copy on fire comes out every fifth of a second. Brought down, his tank whistles and blows up: better be away from it, and the others not |
| All of him | at five lamps, or when the last raider throws his pipe at him, the copies climb on each other's shoulders: a giant over six metres tall, with him sat on top, laughing. It is brought down by striking the two that are its feet, three times. It stamps, sweeps with an arm, throws a copy; each time four of them get up again and go on by themselves; an arm lost, it laughs so hard that the wave has to be jumped. The more he was struck, the longer the giant holds |

Then he gets up, does his bow tie, says he is sorry and goes, rolling his wheel. Whoever falls starts again from where they had got. Only after
this is he found by his machine, and he remembers you.

`/wasteland pesa` goes there before it begins, `/wasteland pesa 2` to the raiders, `/wasteland pesa 3` to the giant. Files: `pesa.luau` (server),
`colosso.luau` (the screen), the clips `pesa_*`, `copia_*` and `gig_*` in `tools/make_buggy_clips.py`.

## The buggy and the chase after Tobia

The **buggy** stands in the mechanic's yard. G to get in and out, W and S to drive and brake, Shift for the nitro, left click for the
harpoon. It stays where it is left; when the game is opened again it is back in the yard.

The **harpoon** sits on a turret on the roof, and always fires. Four yellow corners mark whom it would take: the enemy nearest to where the buggy
points. Hooked, they are dragged, and every metre of road costs them health, down to the last. Up to three can be pulled at a time; standing still,
they work loose after a while. The lookout comes down off the aerial, the drummer off his roof, the Row loses a seat to each shot, the Trainati
bring each other along. The toll booth's legs go with the first harpoon, and it opens; the second takes the man.

With Tobia an ally, he sits on the cushion behind: he holds on to the cage, leans into the bends, and turns the winch's crank while a rope is taut.

Beyond the little church the road widens, and has no end any more. Tobia stands there by his machine. Talk to him: he will have none of it, climbs up
and drives off. He is not running from the wedding, which he was happy about: the Road Eater swallowed him with the caravan, and now he
races to an appointment he no longer remembers, and wants no passengers, since those who rode with him were eaten. Chase him in the buggy; lose him, and he is
found again further on. His **big rig**: half a bus's cab, a plough, an aeroplane's engine. It has
three red rings, and a harpoon goes in each. With a ring caught, stay close and keep the rope tight until the bar is full.

| Ring | What guards it |
|---|---|
| at the back | what falls off the rig: wheels, drums, scrap, an iron ball on a chain. The red on the ground says where |
| on the left | two Moltiplicati on trikes (harpoon or shove), and the rig swerving |
| on the right | Tobia, strolling in front of it. Hit, he laughs and leaves a copy on the road: wait for him to move |

Harpoons that are in stay in. Whoever rolls over starts again from right behind. With three of them the rig stops, and the buggy drags it
to the little church: Tobia is tied up there, still laughing. Lisandra's veil, from the cemetery's flooded crypt, makes him stop (it does
nothing before he is caught). He hands over the ring for her, and Death comes.

`/wasteland tobia` goes back to before he leaves, `/wasteland arpione N` starts at the N-th harpoon (4 is the towing), `/wasteland chiesetta` at the veil's scene, `/wasteland velo` only gives the veil.

## The Grand Prix of the Moltiplicati

A side mission, as soon as there is a buggy. Left of the road, past the little church, is an old **race track**: two laps against three trikes, all driven by
the same man, who never knows whether he has won. On the sand, past the kerbs, the buggy goes slower, and past the tyres at half speed; after four seconds on the
sand, or two and a half past the tyres, one is put back on the track and
stands still for 2 to 4 seconds, longer each time. Whoever is stuck presses **N** and is back at the nearest point of the track, standing for a second and a
half. Whoever gets out is out.

**Three cups**, each harder than the one before (more bombs, with a wider blast: 3, 4 and 5 metres; shorter waits, faster rivals). **Bronze** gives 25 scraps and an exhaust that makes the buggy
faster for good; **silver** 40 scraps and a winch that makes the slingshot stronger; **gold** 80 scraps, and the cup rides on the buggy. Those won stand beside
whoever starts the race. After that there is one's own record to beat, one for each cup.

- **The rivals' grapple**: they aim at whoever is ahead (a row of red lights, for most of a second: who swerves is missed), then for two seconds are pulled
  along and slow them down. It may be the player or another of them. A sharp turn or the nitro snaps the rope early, and whoever held it skids.
- **The slingshot**: the harpoon on whoever is ahead does the same for the player. After two seconds, or firing again, the rope comes off and one is flung on.
  On whoever is beside or behind it spins them round.
- **The three**: the red one rams (he sounds his horn, glows red and comes), the yellow one is always at his grapple, the blue one leaves patches of oil.
- **The public**: the people of the wasteland throw bombs from the edge at where somebody is about to be; the red circle says where they fall. Whoever is in it
  is slowed, and the player hurt too, though never killed. A harpoon on a bomb in the air, or on whoever has one in hand, sends it to whoever is behind. They
  can be dragged or run down too, and are there again at the next race.
- **The short way**: before the last bend, on the left, a passage through the wrecks: some thirty metres shorter, narrow, and with people on its walls who throw
  at nobody but the player.

Code: `gara.luau` (the race), `pista.luau` (grapples, bombs, the three manners, the slingshot; the three cups in `LEVELS`), `pubblico.luau` (screen), `L.short`
in `layout.luau` (the short way).

`/wasteland autodromo` goes there with the buggy; `/wasteland autodromo bronzo`, `argento` or `oro` straight to the grid.

## Tobia as an ally, and the Road Eater

Back in his senses, Tobia has an idea: he can do one thing, be struck and be one more, and out there is somebody big enough for it. Talk to
him in the little church, take the buggy (he rides behind) and drive onto the wide road. The **Road Eater** is a worm of trucks, tankers and
a bus, nearly two hundred metres long. Every blow is marked in red on the ground.

| Part | What to do |
|---|---|
| The hunt | it breaks out of the sand where a red circle lights up and runs beside the road. A harpoon in each of its four tankers, the rope taut until it tears off. It breathes fire sideways, and swerves |
| The boarding | Tobia is on its back and lets himself be struck. Every blow leaves a copy, which walks to an engine: the harpoon keeps the arms off it. Five copies in, and it chokes |
| The mouth | it goes after the buggy (there is a mirror) up to a gorge too narrow for it. Stuck, it spits scrap and fans of fire; when Tobia holds its mouth open, a harpoon in its heart, and pull. Three times. Tobia never stands still: he hangs from its lip while it spits, squats on a blade while it breathes fire, and holds the mouth open with two towers of himself, six to a side |

Nobody dies: whoever rolls over starts again from the same part, and tankers torn off stay off. Beaten, it leaves the key of the wasteland,
ten souls go out, and the oil is back at the filling station. Tobia stays here, just one of him.

`/wasteland divoratore N` starts at the N-th part (4: already stuck in the gorge).

## With other players

A conversation of the story is heard by whoever is close as well (within 9 nodes of who speaks): the same lines and the same
answers on their screen, with the name of who is choosing. What comes of it, a thing or a step of the story, goes to everybody who
was there. Whoever began it turns the lines, a little slower than alone; if they give no answer for 15 seconds anybody may, and if
they walk off the conversation passes to whoever is nearest. Who comes up halfway joins from there. The steps of the two worlds
(`core.storage`) are the whole server's, those who were not there included (`talk.luau`, the same in both worlds).

When Tobia has been towed to the little church, and when the Road Eater is beaten, everybody who is out on the wide road is taken to
the church together, driving or on foot; not who is racing, nor who is this side of the church (`to_church` in `buggy.luau`).

## The signs over their heads

A golden exclamation mark is over whoever has a new mission to give, a question mark over whoever the one under way is waiting for
(`mods/marks`; each character's own file says when, through `segni.luau`, the same in both worlds).

## Missing

Fuel, the other four missions.

**So many and no more.** The enemies are counted (`conta.luau`): whoever is beaten never comes back, not even when the game
is opened again; whoever is left alive is found again. `/wasteland nemici` says how many are left and brings them all back.
