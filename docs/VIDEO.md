# Shooting a video of the game

*[Leggi in italiano](VIDEO.it.md) · [Leia em português](VIDEO.pt.md)*

How to shoot and cut a video of Cubes and Portals: the steps in short, the world to shoot in,
recording, the two ways to cut, the videos already made, the outline with the commands for each
shot, and what to keep out of frame.

## In short

```sh
tools/film.sh                    # 1. the world to shoot in (Release, all unlocked, clock stopped)
#                                  2. in game: F1 no interface, F3 OFF, F11, /time, /shot
tools/video/rec.sh               # 3. Pause starts and stops: clips in ~/Video/CubesAndPortals-video/manual/
python3 tools/video/join.py OUT.mp4 a.mkv b.mkv c.mkv     # 4a. whole clips with transitions
python3 tools/video/voice.py && python3 tools/video/edit.py  # 4b. or a voice-over and a cut with titles
```

Before pressing Pause: the game already open, the F3 panel closed, the chat commands already typed,
and 4 seconds of waiting after every teleport.

## The world to shoot in

```sh
tools/film.sh                 # creates worlds/film/ the first time, then resumes it
NAME=Giacomo tools/film.sh    # the name above the character, for third-person shots
tools/film.sh --fresh         # from scratch: worlds and marks deleted
tools/film.sh --server        # the server only, left running; clients open and close
```

It is `tools/track.sh`'s world, apart from the one you play in: the plaza, every world unlocked and
you as owner. Every room has the `film` mod (`tools/film_mods/film`):

| Command | What it does |
|---|---|
| `/time noon\|dusk\|night\|HH:MM`, `/weather clear\|rain\|storm` | light and weather; then they stay put, so a retaken shot has the same light |
| `/mark NAME`, `/shot NAME\|N\|next`, `/shot`, `/unmark NAME` | keeps place, look and room; goes back there from any room; lists them; deletes one |
| `/look DEGREES [PITCH]`, `/lookat X Y Z` | turns the view exactly (0 north, 90 east) |
| `/creative on` + F | fly and take no damage |
| `/go ROOM`, `/tp X Y Z` | to a room, to a point (`/go` alone lists the rooms) |

No hunger and, if you die, the bag stays with you: no graves in frame. With `--played` a scripted
client (`--play-seconds`, `--walk-path`, `--use-at`) looks and sounds like a played game.

In the client:

| | |
|---|---|
| F1 | hides hands, hotbar, crosshair and what worlds draw on screen; centre notices and chat stay |
| F3 | the debug panel (FPS, chunks, network): **keep it off**, it spoiled every clip of 2026-12-05 |
| F11, V | full screen, third person |
| Options > Video | 1920x1080, view distance at maximum, shadows on, fixed FOV, FPS capped at 60 |
| Options > Mouse | low sensitivity, for slow pans |

- `/go ROOM` only works from the room the client joined: to change world, close the client and open
  it again.
- The Inferno and the arena are dim (their own glow, core.world_glow): for a video, gamma 1.3-1.5.
- A used paddock kart stays where you leave it; empty slots fill only when the server restarts.

## Recording: `rec.sh`

```sh
tools/video/rec.sh         # starts; again to stop
tools/video/rec.sh stop    # stops, if recording
```

- **The key.** On this PC it is **Pause** (Cinnamon, Settings > Keyboard > Custom shortcuts,
  "Registra Cubes and Portals"): it works with the game in front. A click at the start and a sound at
  the end, which do not end up in the video.
- **The picture.** The screen with the "Cubes and Portals" window, at 60 fps, no pointer; x264
  ultrafast CRF 16: big files (about 400 MB a minute), nearly lossless.
- **The sound.** Only the game, on a dummy `cnp_rec` output looped back to the speakers: YouTube and
  notifications stay out. **The game must already be open** when you press, or the clip is silent.
- **The files.** `~/Video/CubesAndPortals-video/manual/clip-YYYYMMDD-HHMMSS.mkv` (change it with
  `CNP_VIDEO_DIR`). Rename them after the world (`arpg.mkv`): the cut takes them by name. ffmpeg
  errors in `$XDG_RUNTIME_DIR/cnp-rec/ffmpeg.log`.
- **Needs** X11 (not Wayland), `pactl`, `xdotool`, `ffmpeg`.

Press before the action and let it run: long clips are fine. Really play: hits that land, portals on
panels, wall runs. Scripted shots show the worlds but not the game.

## Cutting

### Whole clips with transitions: `join.py`

```sh
cd ~/Video/CubesAndPortals-video/manual
python3 ~/dev/Cubes\ and\ portals/tools/video/join.py ../cut.mp4 gara_kart.mkv arpg.mkv fronte.mkv
```

The clips in the order given, whole, with a 1 s transition between each (in turn: fade, smoothleft,
circleopen, fadeblack, dissolve) on picture and sound, and a fade at both ends. Out comes 1080p60
CRF 18: 7 minutes in about 4 minutes, 770 MB. To shorten a clip, cut it first:

```sh
ffmpeg -ss 12 -to 70 -i gara_kart.mkv -c copy gara_kart_short.mkv   # from second 12 to 70
```

Find the right point with `ffplay CLIP` (it prints the time; arrows ±10 s).

### Voice-over and titles: `voice.py` and `edit.py`

- **`script.tsv`**: the voice text, `ID<TAB>text` in English, one line per segment.
- **`voice.py`**: voices with Piper (`~/.local/share/piper`, voice `en_US-ryan-high`, slowed to
  1.2), pitch -10%, bass, -18 LUFS. It prints each voice's length: its segment must last at least
  that plus half a second.
- **`edit.py`**: in `SEGS` each segment is (clip in `raw/`, start, length, voice, title). `None`
  gives the title on black, `"END"` the closing. Titles bottom left, 0.4 s fades, game at 30% under
  the voice. The closing's version is written in the script: update it.

To replace a shot: the clip in `raw/`, change its line in `SEGS`, run `edit.py` again.

## Videos made

| Date | Video | How | Notes |
|---|---|---|---|
| 2026-12-02 | [the first](https://www.youtube.com/watch?v=WdtsBnpiZpA), 2:45, 0.21.0-alpha.5 | scripted shots, `voice.py` + `edit.py` | good: race, platformer, wastes, skies, tower defense; weak: arena, chambers, parkour, shooter; the sound was the whole PC's |
| 2026-12-05 | [the second](https://www.youtube.com/watch?v=mxA13AFd6OE), 7:10, 0.21.0-alpha.8 | five clips by hand with `rec.sh`, `join.py` | race, platformer, shooter, wastes, front; the F3 panel on in all of them |

The files are in `~/Video/CubesAndPortals-video/`: `raw/` scripted shots, `manual/` hand clips,
`voice/`, `seg/` segments from `edit.py`.

Still to shoot, by hand: the arena with demons falling, a portal on a panel in the test chambers,
walls and grappling hook in the parkour, the backrooms, the sandbox, the engine (see the outline).

## Outline

For a full video. Each shot: what is seen, how to get there, the mark name.

Still open: a second person to show multiplayer (without one, there are the track's and the front's
bots); how much of the lab and the Host to show without giving the ending away; music, under a
licence YouTube will not dispute; subtitles in English, Italian and Portuguese.

### 0. Opening, 15-20 s: the portals

- walk through a plaza portal into another world with no cut — `apre-portale`;
- a kart through the portal of the portal track (`/track portal`) — `apre-kart`;
- out of the little door in the garden hedge (plaza, near 31 20 43) one sixteenth tall —
  `apre-giardino`;
- a 3x3 hut with the 15x15 pocket room inside — `apre-tasca`.

### 1. What it is, 20-30 s

A block game where the portals are real: you see through them, cross them with no loading, they lead
to other worlds, even on other servers. 15 worlds, multiplayer, Luau mods, open source, in alpha.
Under it, the flight over the plaza — `piazza-alto`.

### 2. The plaza, 30-40 s

- the gates, built like their world: arena (28.5 21 64.5), wastes (78.5 21 34.5), chambers
  (84.5 21 84.5), backrooms (16.5 21 28.5), parkour (16.5 21 52.5), front (90.5 21 58.5), green pipe
  (40.5 21 26.5), arcade cabinet (56.5 21 26.5) — `piazza-cancelli`;
- in a portal the world is seen live — `piazza-finestra`;
- the lab gate, a dead frame of dark steel — `piazza-chiavi`.

### 3. The worlds, 30-45 s each

| World | What to shoot | Commands | Mark |
|---|---|---|---|
| Track | race against bots, power-ups, loops, podium; garage; fast food | `/track grand\|loops\|portal\|inferno`, `/track power shell`, `/garage` | `pista-via`, `pista-loop`, `pista-podio` |
| Inferno | caves, lava, fortresses, the guardian | `/inferno hall`, `/inferno brazier 1` | `inferno-lava`, `inferno-guardiano` |
| Arena | five weapons, waves of demons | `/go arena` | `arena` |
| Wastes | isometric point and click, town, the Butcher | `/arpg town`, `/arpg butcher`, `/arpg level 20` | `arpg-citta`, `arpg-boss` |
| Test chambers | cubes, light bridges, gel, funnel, walking on walls | `/chamber 4`, `/chamber 16`, `/chamber 18`, `/chamber 19` | `camere-gel`, `camere-imbuto` |
| Backrooms | pools, suburb, clowns | `/backrooms pool\|suburb\|party` | `back-piscina`, `back-clown` |
| Parkour | walls, slides, grappling hook, the tower | `/parkour 1`, `/parkour tower 3`, `/parkour summit` | `parkour-muri`, `parkour-cima` |
| Platformer | side view, powers, boss | `/plat 1-1`, `/plat fire`, `/plat boss` | `plat` |
| Arcade shooter | the fighter from above, waves | `/shmup wave 5`, `/shmup power` | `shmup` |
| Tower defense | turrets, waves | `/defense turrets`, `/defense wave 5` | `defense` |
| Sky islands | owl-folk, gliders, the Manta | `/skies village\|kit\|manta` | `cielo-alianti`, `cielo-manta` |

### 4. The sandbox, 60-90 s

- villages and events: `/town`, `/town city`, `/village siege|feast|caravan` — `sandbox-villaggio`;
- the sky: `/time midnight`, `/sky aurora|meteors|eclipse|impact`, `/weather storm`,
  `/season winter` — `cielo-notte`;
- trophies and hidden portals: `/trophies sites`, `/trophies go well` — `trofei-portale`;
- your room, the pocket room, the garden with the ladybird — `stanza`, `tasca`, `giardino`;
- circuits, photo album, `/workshop` — `circuiti`, `officina`.

### 5. The story, 30-45 s

The seven keys; the lab and the Host (`/laboratorio 1|2|3|4|fuga|leva`); the front
(`/vehicle heli|plane`); the assault and the jeep escape — `lab-cancello`, `fronte`, `assalto-fuga`.

### 6. The engine, 45-60 s

- portals: recursion, moving portals, rooms bigger inside. A separate session:
  `tools/portallab.sh` (`/lab room`, `/lab loop3`, `/lab tiny`, `/lab spin`);
- friend servers: needs two servers (README, "A sandbox with two portals... on three servers");
- mods: an editor, a line changed, F5 showing it in game;
- the launcher, the three languages, Linux, Windows and macOS.

### 7. Closing, 15 s

Where to download it, that it is an alpha, how to help; the plaza at dusk (`/time dusk`) —
`chiusura`.

## What to keep out of frame

- **The F3 panel.** It covers the top left corner and cannot be removed in the cut without also
  covering the worlds' scores.
- **After a teleport** distant ground has holes for about 4 seconds, longer after a `/go` or `/shot`
  to another room.
- **Chat commands**: type them before recording; the chat fades by itself.
- **Centre notices** stay even with F1: wait for them to go.
- **The shooting world is not the released game**: everything unlocked, you are owner, the assault
  starts with 100000 credits. The video must not say that is how it starts.
- **Heavy front vehicles**: on the ground they barely move; better the plane or the helicopter.
- **Choppy footage**: Release build (`tools/film.sh` uses it) and FPS capped at 60.

## After publishing

- The link in the three READMEs, at the top: the thumbnail to the new video, the old ones beside it.
- A line in "Videos made", here and in both translations.
- Players' comments in `TODO.md`, under "From a player's comment".
