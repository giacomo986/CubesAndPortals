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
  church (440) and, from 500 on, the wide road; on the left past the church, the old race track Tobia drives round. Round them dunes, red canyons, wrecks, bones, telegraph poles.
* **The Moltiplicati**: raiders, all the same man. They are alive: at a quarter of their health they
  drop their scrap and run.
* **The corrupted**: the caravan's passengers the fracture has spoilt for good. Not saved, but put an end to.
* **Scrap**, the coin: the mechanic patches you up (10) and sells spanners (6).
* **The passenger list**, the first mission: the list is at the back of the bus (right click); each of them
  repeats one sentence, and the right name unmasks them. The wrong one calls two raiders. With all four
  done, the mechanic has the **buggy** ready.

No digging or building here.
`/wasteland meccanico | autobus | ospite N | forte | chiesa | buggy | tobia | arpione N | velo | chiesetta | spurgo | fila | palo | tamburino | trainati | casellante | rottami | nemici | capo` (admin).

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

## The buggy and the chase after Tobia

The **buggy** stands in the mechanic's yard. G to get in and out, W and S to drive and brake, Shift for the nitro, left click for the
harpoon. It stays where it is left; when the game is opened again it is back in the yard.

Beyond the little church, left of the road, is an old **race track**: a closed ring. Tobia stands there by his machine. Talk to him: he will
have none of it, climbs up and drives off. Whoever goes round in a ring never arrives, and so is never late. Chase him in the buggy; lose him, and
he comes round again. His **big rig**: half a bus's cab, a plough, an aeroplane's engine. It has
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

## Tobia as an ally, and the Road Eater

Back in his senses, Tobia has an idea: he can do one thing, be struck and be one more, and out there is somebody big enough for it. Talk to
him in the little church, take the buggy (he rides behind) and drive onto the wide road. The **Road Eater** is a worm of trucks, tankers and
a bus, nearly two hundred metres long. Every blow is marked in red on the ground.

| Part | What to do |
|---|---|
| The hunt | it breaks out of the sand where a red circle lights up and runs beside the road. A harpoon in each of its four tankers, the rope taut until it tears off. It breathes fire sideways, and swerves |
| The boarding | Tobia is on its back and lets himself be struck. Every blow leaves a copy, which walks to an engine: the harpoon keeps the arms off it. Five copies in, and it chokes |
| The mouth | it goes after the buggy (there is a mirror) up to a gorge too narrow for it. Stuck, it spits scrap and fans of fire; when Tobia holds its mouth open, a harpoon in its heart, and pull. Three times |

Nobody dies: whoever rolls over starts again from the same part, and tankers torn off stay off. Beaten, it leaves the key of the wasteland,
ten souls go out, and the oil is back at the filling station. Tobia stays here, just one of him.

`/wasteland divoratore N` starts at the N-th part (4: already stuck in the gorge).

## Missing

Fuel, the other four missions.

**So many and no more.** The enemies are counted (`conta.luau`): whoever is beaten never comes back, not even when the game
is opened again; whoever is left alive is found again. `/wasteland nemici` says how many are left and brings them all back.
