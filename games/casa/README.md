# The house

*[Leggi in italiano](README.it.md) · [Leia em português](README.pt.md)*

The only place in all the worlds that is not made of blocks: a sitting room with its kitchen, 9 metres by 6, that Bruno's device
opens the door of (`mods/miccia/bracciale.luau`; the story is in `docs/STORY.md`). One mod, `mods/casa`: `layout.luau` what stops a
body (blocks nobody sees, cut to the furniture's measure), `init.luau` the door, the lever and what is drawn, `modelli.luau` the list
of the models. The models bring their own light (`docs/MODDING.md`, "A model that brings its own light").

## Getting there

After the ending of Pepe and Bruno one has the device. To try it: `/give NAME miccia:bracciale` in the sandbox, hold it, right click.
The door comes shut and opens by itself when the room is all loaded (`core.portal_ready`): the first time it takes a few seconds,
because the room is started then, and it is stopped a minute after the last one leaves. Far from the door the leaf is shut again. The
opening is flat, on the wall's face on both sides: no passage, and the walls are only those of the world one is in.

## In there

The lever by the door brings the evening, and the day again, for everybody. In the mirror near the desk you see yourself: the only
thing in there made of cubes. If the door that brought you has gone, the outer door is shut: two right clicks on it take you to the plaza.

## One thing for every world

They are things a house may well have, and none of them is explained. The little world of cubes on the desk is the sandbox; the
interrupted chess game, red against blue with a flower between them, the valley of the two armies; the two cups at its ends, a blue
one and an orange one, the test rooms; the lit stove the Inferno, and the chainsaw leaning on the firewood the arena; the cassette
recorder the laboratory; the stopped watch the track; the yellow torch the Backrooms; the rope on the hook the parkour; the manta
the sky islands; the crystal with the small crossbow before it the defence; the ship the Shoal; the spade with earth still on it the
graveyard; the plant in a rusty tin the Wasteland; the barrel the Grey Waste and the crypt; the gamepad before the television the
platformer and the shooter; the drawing of a cube in a cube, its line for a name left empty, the Threshold. `tools/casa/casa_oggetti.py`
puts them there.

## How it is made

`tools/casa` (Blender with Cycles, then Python): downloads the furniture, builds the room, bakes the light of the two states, cleans
it and writes the models here. The furniture is by Poly Haven, public domain: see [CREDITS.md](CREDITS.md).
