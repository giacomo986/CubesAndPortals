# Running a server

*[Leggi in italiano](ADMIN.it.md) · [Leia em português](ADMIN.pt.md)*

Everything an owner or a member of staff can do to a `cnp_server`: the commands, who may use
them, the flags and the `server.conf` keys, the scripts, and what each one keeps on disk. The
code is [`src/server/admin.h`](../src/server/admin.h) and `admin.cpp`; every command goes
through one function there, whichever way it was typed.

## Contents

- [Where commands come from](#where-commands-come-from)
- [Roles and permissions](#roles-and-permissions)
- [Commands](#commands)
- [In-game pages](#in-game-pages)
- [Flags and server.conf](#flags-and-serverconf)
- [Keeping it running](#keeping-it-running)
- [Restarts, stops and maintenance](#restarts-stops-and-maintenance)
- [What mute holds](#what-mute-holds)
- [Rules to accept](#rules-to-accept)
- [Alt accounts](#alt-accounts)
- [Update check](#update-check)
- [Visits, logs and reports](#visits-logs-and-reports)
- [Blocks: inspect and rollback](#blocks-inspect-and-rollback)
- [Backups](#backups)
- [Webhooks](#webhooks)
- [Portals between servers](#portals-between-servers)
- [Friend servers](#friend-servers)
- [What is kept, and where](#what-is-kept-and-where)
- [Limits](#limits)

## Where commands come from

| Way in | How | Role |
|---|---|---|
| Chat | `/ban bob 2h griefing` typed in the game | the player's own |
| Console | the server's stdin, without the slash: `ban bob 2h griefing` | above every role |
| RCON | `--rcon PORT --rcon-password PW`, TCP on 127.0.0.1 only; `CNP_RCON_PASSWORD=PW tools/admin.sh -p PORT ban bob 2h` | above every role |
| Pages | `/admin` in the game, buttons that run the same commands | the player's own |

The RCON protocol is plain lines: the password first (answered `ok`), then one command a
line, each answered by its lines and a line holding a lone `.`. Put the password in
`server.conf`, not on the command line, where `ps` shows it.

`/help` lists the commands the caller may use. A mod may not declare a command with an
admin command's name, nor `page` or `admin`.

## Roles and permissions

`guest < player < helper < moderator < admin < owner`.

- **guest**: a player with no identity (no key). Nothing can be given to a guest, because a
  name without a key is a label anybody can type.
- **player**: everybody with a key, unless given more.
- **owner**: `--owner NAME` (the client passes it for the worlds it starts itself), or
  `/role NAME owner` from the console.

Roles are given by key: a player keeps theirs under another name. Nobody gives a role equal
to or above their own, and nobody acts on a player of the same role or above (the console
excepted).

`/role NAME ROLE ROOM` gives a role in one room only: in that room the player has the higher
of the two. A moderator of the arena is a player in the sandbox.

Each command asks for a permission, and each permission wants a least role. The defaults:

| Role | Permissions |
|---|---|
| helper | `mute`, `pages`, `staffchat`, `warn`, `reports`, `notes`, `players`, `inspect` |
| moderator | `kick`, `ban`, `creative`, `announce`, `whois`, `rollback`, `bag`, `alts` |
| admin | `ban.ip`, `access`, `roles`, `restart`, `maintenance`, `motd`, `rules`, `logs`, `backup`, `time`, `portals`, `give`, `oldbags` |
| owner | `perms`, `federation` |

`/perm PERMISSION ROLE` (owner) moves a permission to another role; `/perm` lists them.
`/perm PERMISSION nobody` shuts it to everybody, the owner too (only the console is above it).
A survival world (`--survival`) starts with `creative` at `nobody`: no catalogue (C) for anyone;
`/perm creative owner` (from the console) gives it back.
A role's own name is a permission too (`moderator`), for a mod that has no better word.

Mods: `core.command(name, help, perm)` gates a mod's command; `core.has_perm(player, perm)`
and `core.role(player)` ask (see [`API.md`](API.md)).

## Commands

Every chat command, the players' and the mods' too, with what it does: [`COMMANDS.md`](COMMANDS.md).

Durations are `45s`, `30m`, `2h`, `7d`, `1w`. NAME is a player online in any room, or the
owner of that name on this world, or the bare name.

### Who may come in

| Command | Permission | What it does |
|---|---|---|
| `/perms` | anybody | Your role here |
| `/role [NAME [ROLE [ROOM]]]` | roles | List the roles given; see one player's; give one (in one room with ROOM). `player` takes it away |
| `/kick NAME [reason]` | kick | Out of every room, the portal windows too; the client goes back to the title saying why |
| `/ban NAME [time] [reason]` | ban | Out and kept out, for a time or for good. A name with an owner bans the owner's key; a name without one bans the address it last came from as well |
| `/banip NAME\|ADDRESS [time] [reason]` | ban.ip | Keep an address out |
| `/unban NAME\|ADDRESS` | ban | Lift a ban. Lifting a friend server's ban here keeps it lifted |
| `/bans` | ban | Who is banned, by whom, until when |
| `/mute NAME [time] [reason]` `/unmute NAME` | mute | Hold a player's chat, and their words wherever a mod passes them on (below). A name nobody owns yet is muted by name, and the mute holds when it comes with a key |
| `/whitelist on\|off\|list\|add NAME\|remove NAME` | access | Only the listed players, and staff, come in |
| `/perm [PERMISSION ROLE]` | perms | Which role each permission wants |
| `/warn NAME reason` | warn | A warning; three in 30 days are a day's ban |
| `/rules [set TEXT\|off]` | anybody (rules to change) | The rules everybody accepts; setting new ones asks everybody again |
| `/accept` `/leave` | anybody | Accept the rules, or leave the server not accepting them |

### The server's life

| Command | Permission | What it does |
|---|---|---|
| `/restart [5m\|now\|cancel] [reason]` | restart | Restart with warnings on every screen (10m, 5m, 1m, 30s, 10s and the last seconds). The server leaves with exit status 75 for `tools/serve.sh`; clients put out as "restarting" join again by themselves |
| `/stop [5m\|now\|cancel] [reason]` | restart | The same, and the server stays stopped |
| `/maintenance on [text]\|off` | maintenance | Only staff come in; the others are put out with the text. The server list in the client shows "maintenance" |
| `/motd [TEXT\|off]` | motd (to change) | The message of the day, said in chat to each player coming in |
| `/announce TEXT` | announce | A notice on every screen |
| `/backup` | backup | Copy every world file now |
| `/metrics` | logs | Uptime, players and windows per room, the longest gap between ticks |
| `/weather [clear\|rain\|storm] [MINUTES]` | admin | The sandbox's sky (`mods/weather`): with no word, what it is and how long it lasts; with one, that sky now, for MINUTES or the usual time |
| `/time [day\|noon\|dusk\|night\|midnight\|dawn\|HH:MM]` | time (admin) | The clock of the world you are in, in every world: with no word, the hour; with one, that hour at once for everybody there. In the sandbox, turned back past midnight it counts a day, as a night slept through |
| `/story NAME [keys all\|WORLD...\|ending\|clear]` | admin | A player's story progress, the player being in your world: with no word, how many keys and whether l'Ospite is beaten. `keys all` or `keys pista inferno ...` records those keys and puts them in the bag (worlds: pista inferno arena arpg chambers backrooms parkour); `ending` is all seven and l'Ospite beaten, which opens the front and the assault and gives the rewards; `clear` takes it all back (`mods/keys`) |
| `/season [spring\|summer\|autumn\|winter]` | admin | The sandbox's season (`mods/weather`, five days each): with no word, which and what day of it; with one, the first day of that season this year |
| `/difficulty [peaceful\|easy\|normal\|hard]` `/peaceful [on\|off]` | admin | How hard the world is -- the room the admin is in, each room of a server its own (`mods/rules`, core.set_difficulty): peaceful sends every creature that fights away and lets none out; easy and hard scale their blows, their numbers and hunger. Kept in WORLD.difficulty (`--difficulty`) |
| `/rule [NAME on\|off]` | admin | The world's rules (`mods/rules`, core.set_rule): keep_bag, day_cycle, weather_cycle, hunger, and whatever else the world's mods declare (the event `rules:declare`, said in `mods/rules/init.luau`); kept in WORLD.rules. The pause menu's World button shows them all on `/page world`, with the weather, the hour and the season, as buttons for an admin |
| `/trophies sites` `/trophies go ID [place] [NAME]` `/trophies home [NAME]` | admin | Where the five hidden portals are and whether each is built; you or NAME in front of one (`well`, `summit`, `lake`, `hill`, `circle`) or, with `place`, into the place it leads to; NAME (or you) into their own room (`mods/trophies`) |
| `/village siege\|feast\|caravan\|incoming` | admin | Starts one of the villages' events now in the village the admin stands in (`mods/villagers`): a siege warned of now and coming at nightfall, the harvest feast in its square, a caravan to the nearest other village (none when one is out already or its chests have nothing to spare), or one coming from a village 100-900 away nobody has visited, along the paths (none when no such village is joined by them) |
| `/go [ROOM]` | go (admin) | With no word, the rooms of this server and whether each is up or started on demand; with one, you to that room's spawn (a room on demand is started), after a countdown of at least 3 s while it is sent to you. Then `/tp` for a place in it |
| `/tp X Y Z` `/tp X Z` `/tp NAME` | tp (admin) | You to that place in the room you are in; with X Z only, onto the ground there (the highest floor with two free nodes above). The place is sent to you first: you go after a countdown of at least 3 s, longer while it is still coming, 12 s at most, and play on meanwhile (onto the ground, not before the ground there is made: half a minute, then it is called off); with a name, to that player, or to the spawn of the room they are in. X Y Z may have decimals and go up to a billion nodes from the middle |

### Players

| Command | Permission | What it does |
|---|---|---|
| `/seen NAME` | anybody | When a player was last here, and for how long in all |
| `/players [7d]` | players | Who came in lately, visits and time played |
| `/whois NAME` | whois | Key, names used, addresses, warnings, notes, bans |
| `/alts NAME` | alts | Other players who came in from an address this one came from, and which are banned |
| `/bag NAME` | bag | What a player carries, square by square, and what their backpacks hold; offline, the bag kept here; and whether it went to a friend server |
| `/kill [NAME]` | anybody (themselves), moderator (somebody else) | Dies and comes back at their bed or the spawn, creative mode or not (`mods/creative`); armour wears a little, as from any blow |
| `/giveup` | anybody, in a world with a trial | Gives the trial up (`mods/keys`): dies, then is walked through the world's way in (opening 0) and comes out on the sandbox by that world's gate; a body that cannot be hurt is only walked through |
| `/creative on\|off` | admin | Creative mode for themselves (`mods/creative`): flying without the jetpack, no damage, digging ten times as fast. Kept by name across restarts. In a world of the title screen its player is the owner, so it is free there. `/creative TEXT` is still the catalogue's search, under the `creative` permission |
| `/give NAME ITEM [COUNT]` | give | Items by name (`chest:box`) into an online player's bag |
| `/report NAME what happened` | anybody | A report for the staff, told at once to those online |
| `/reports` | reports | The latest reports |
| `/note NAME text` | notes | A note on a player, shown in `/whois` |
| `/sc TEXT` | staffchat | Chat between the staff online |
| `/logs [N] [ACTION]` | logs | The latest admin actions, all or one kind (`ban`, `rollback`...) |

### Blocks

| Command | Permission | What it does |
|---|---|---|
| `/inspect X Y Z [ROOM]` | inspect | The last ten players who changed that block, from what to what, when |
| `/rollback NAME DURATION [ROOM]` | rollback | Put back every block that player changed in that time |
| `/oldbags NAME [N]` | oldbags | The copies of a bag that lost out between friend servers; with N, that one given back (the bag it replaces is kept aside in its turn) |

### Portals and friend servers

| Command | Permission | What it does |
|---|---|---|
| `/portals` | portals | Where each room's openings lead, the portals between rooms built in the world and which mouth each has now, and which servers send players in, how many, from where |
| `/friend add NAME HOST:PORT KEY [shares]` | federation | A friend server; `shares` is any of `bans,presence,chat,bags,portals,mods`, all by default; a NAME already there is replaced |
| `/friend remove NAME` `/friend list` | federation | Stop being friends (its bans are lifted here); the friends, and when each was last heard |
| `/fed TEXT` | anybody | Chat to the players of every friend server |
| `/where NAME` | anybody | Here (and in which room), or on which friend server |

### Pages

| Command | Permission | What it does |
|---|---|---|
| `/page [NAME]` | anybody | The in-game pages, or one of them |
| `/admin` | pages | The administration page |

## In-game pages

`/admin` opens a page with who is online and buttons to kick, ban and mute; from there
`bans`, `whitelist`, `roles`, `perms`, `running` (restarts, maintenance, message of the day,
backups), `players`, `reports` and `log`. Everybody has `server` (the rooms and who is in
them), `mods`, `here` (where you stand and whose ground it is), `rules` and the pages mods add.
A page shows only what its viewer may do, and each button runs the command typing it would.

Pages are laid out by the server in English. A client that translates a label or a button
draws the translation smaller when it is wider than the room it was given, down to two thirds
of the size, and past that the English words, which fit by construction.

## Flags and server.conf

`--config FILE` reads flags from a file where it stands on the command line, so flags after it
win. One `key value` or `key = value` a line, meaning `--key value`; `key = true` is a bare
flag; `#` starts a comment; `[room NAME]` starts the flags of one room.

```
# server.conf
listen = 25300
world-file = worlds/main.world
owner = alice
rcon = 25399
rcon-password = change-me
motd = Welcome! /help lists the commands.
rules-file = rules.txt
restart-at = 04:00
backup-every = 6h
backup-keep = 8
max-per-address = 3
watchdog = 60
federation = 25480
webhook = https://example.org/hooks/server
```

| Flag | What it does |
|---|---|
| `--owner NAME` | Whoever plays under NAME with a key is the owner |
| `--rcon PORT` `--rcon-password PW` | Admin commands over TCP on 127.0.0.1 |
| `--motd TEXT` | The message of the day |
| `--rules-file FILE` | The rules to accept, from a file (several lines); see below |
| `--no-update-check` | Do not ask GitHub whether a newer release is out |
| `--restart-at HH:MM` | A restart every day at that local time, with ten minutes of warnings |
| `--backup-every 6h` `--backup-keep N` | Backups while running; the newest N stay (5) |
| `--block-history` | Write down every block a player changes, for `/inspect` and `/rollback` (off) |
| `--max-per-address N` | At most N players from one address |
| `--watchdog S` | A room stuck for S seconds aborts the server with its stack printed |
| `--federation PORT` | Friend servers' TCP port, under the ticket key (`--ticket-key`, or WORLD.sign) |
| `--webhook URL` | Admin actions, start, stop and reports POSTed there |
| `--user-mods DIR` (repeatable) | Mods of your own beside the game's, loaded with them as one set; in a `[room NAME]` for that room only, except a mod with `rooms = all`, which every room gets ([MODDING](MODDING.md#the-players-own-mods)) |
| `--no-mod NAME` (repeatable) | That mod is found and not loaded; its blocks in the world turn magenta until it is back |
| `--max-players N` `--require-identity` `--no-observers` | Seats; players must have a key; no portal windows from other worlds |
| `--report FILE` `--since 7d` `--json` | No server: what a world file remembers, printed; `--json` as one JSON object |
| `--names` `--free-name NAME` | No server: who owns each name; let one go |
| `--map-tiles DIR` | No server: the world file from above, PNG tiles and `index.html` in DIR, then exit. For a running world, use it on a `/backup` copy |
| `--survival` | One room's (the sandbox's): no plaza, the spawn on dry land the seed picks, the themed worlds behind portals scattered over the land; `creative` starts at `nobody`. The title menu's "Mode: Survival" writes `survival` to the world's `mode` file and passes it; `tools/track.sh --survival` too |
| `--no-plaza` | One room's: no plaza (`core.plaza()` is nil, so the mods put nothing of theirs on it) and nothing else of `--survival`'s; the workshops' template has it |
| `--difficulty peaceful\|easy\|normal\|hard` `--peaceful` | One room's (the sandbox's): that difficulty from the start (`--peaceful` is peaceful), and kept so in WORLD.difficulty beside the world file, its name a line (none is normal) -- what the room is at its next start without the flag. `/difficulty` and the title menu's "Monsters" button (new world, or a saved world's Edit) write the same file. The rules (`/rule`) are kept beside it in WORLD.rules, `name = value` a line |

The rest of the flags (world, mods, portals, rooms) are in the [README](../README.md#server-cnp_server).

## Keeping it running

```
tools/serve.sh -l logs -k 14 -w https://example.org/hooks/server \
    build-release/src/server/cnp_server --config server.conf
```

- Starts the server again when it restarts (exit status 75: `/restart`, `--restart-at`) or
  crashes (a `--watchdog` abort included), five seconds after a crash.
- Leaves it stopped after `/stop`, Ctrl+C or SIGTERM (exit status 0), and gives up after five
  crashes in ten minutes.
- Writes everything the server prints to `LOGDIR/server-YYYY-MM-DD.log`, a file a day, the time
  on every line; files older than `-k` days (14) go.
- `-w URL` POSTs each crash and the giving up, with the same fields as `--webhook`.
- Its stdin is the server's, so the console still works under it.

## Restarts, stops and maintenance

A restart or stop counts down with a notice on every screen, then puts everybody out with the
reason "restarting" or "stopping" and saves. A client put out by a restart goes back to the
title and joins the same server again by itself once it answers (for three minutes). `/restart
cancel` stops the countdown.

Maintenance keeps everybody but staff out; whoever is in and not staff is put out with its
text. It survives a restart, until `/maintenance off`.

## What mute holds

A muted player's own chat is held, and so is whatever a mod says to others while running their
command, page action, panel click or message. And the words they handed a mod are noted: a
mod's chat line, notice or page line that carries three of those words in a row (twelve
letters or more, or all they said if that is less) reaches only them, then or later -- a letter
delivered on a later tick, a note pinned on a board. A held page line reads `(held: NAME is
muted)`. Words are noted while the player is muted and kept while they stay muted and for an
hour after; what they said in under six letters is not. The log says each time a line is held.

A mute also stops what a player does towards others: market stalls (`trade`), sitting down at a
new chess or card game (a game already under way goes on), adding owners to a territory, and
the letterbox (`passport`). A mod that adds a way of reaching other players asks `core.is_muted`.

**Bags between friend servers.** A player who plays on here while the friend holding their bag
cannot be reached has two copies. When the two meet, the one that moved most between servers stays
and the other is kept in the `bagold` rows; `/oldbags NAME` lists them and `/oldbags NAME N` gives
one back.

## Rules to accept

With `--rules-file FILE` (or `/rules set TEXT`), each player coming in sees the page `rules`
with the text and two buttons, Accept and Leave. Until they accept they cannot chat, run
commands other than `/rules`, `/accept`, `/leave` and `/help`, or break or place blocks; the
page comes back each time they try. Staff are taken to have accepted. Setting different rules
asks everybody again; the same text read again at a restart does not. `/rules off` removes
them.

## Alt accounts

`/alts NAME` lists the other players (keys) who came in from any address that player came
from, with which of them are banned. When a player comes in from an address a banned player
used, the staff online are told at once (`[alts] bob came in from where eve did, who is
banned`). An address is not a person: a household, a school or a phone network shares one.

## Update check

A server that listens asks GitHub once, at start, whether a release newer than its own is out
(the same question the client's title screen asks). When one is, the log says so, and every
admin online and each admin coming in is told in chat. `--no-update-check` turns it off.

## Visits, logs and reports

Each visit is a row: who, from which address, in which room, from when to when, and why it
ended. A crash leaves visits open; the next start closes them and logs it as an unclean stop.
Every admin action goes to the admin log with who did it, to whom, and the details.

**A mod an error switches off** -- a handler, a step or a system that fails stops its mod for
everybody in that world -- is said in the chat of every player there who has the `logs`
permission (admins, by default): `[mod] keys switched off: handler for 'keys:level': ...`. The same
line goes to the server's stderr, and `/page mods` lists the mod as stopped, with the reason.

`cnp_server --report worlds/main.world --since 7d` prints, without stopping the server:
players and their time, most at once, joins by hour, rooms, who was turned away and why,
staff actions, restarts and crashes, and arrivals through portals from other servers.
With `--json` the same numbers come as one JSON object (`players`, `visits`,
`seconds_played`, `most_at_once`, `joins_by_hour`, `most_played`, `rooms`, `refused`,
`staff_actions`, `server`, `crossings_in`), for a program to read.

## Blocks: inspect and rollback

Only with `--block-history` (`block-history = true` in server.conf): off by default, and then
nothing is written down and `/inspect` and `/rollback` only say so. With it, every block a player
breaks or places is written down: the room, the cell, what was there, what it became, who and
when. They go to the file together every five seconds; a month is kept.

`/rollback NAME 2h` puts each cell that player changed in the last two hours back to what it
was before their first change in that time, unless somebody changed it after them: that
change stays. Those rows are then gone, so a second rollback does nothing. What the player
got from the blocks stays in their bag; `/bag` and the item commands are for that.

## Backups

`--backup-every 6h` and `/backup` copy every world file next to itself as
`NAME.backup-YYYYMMDD-HHMMSS`, with SQLite's online backup on a thread of its own, while the
server runs. The newest `--backup-keep` stay.

To go back to one: stop the server, keep the current file aside, copy the backup over the world
file (the `.key`, `.sign` and `.lock` files beside it stay as they are), and start it again.

## Webhooks

With `--webhook URL`, each admin action, each `/report`, and the server's start (`unclean
start` after a crash) and stop are POSTed as JSON:

```json
{"event":"ban","by":"alice","target":"bob","detail":"until 2026-10-28 18:00, griefing",
 "at":1793120997,"content":"[ban] alice bob: until 2026-10-28 18:00, griefing",
 "text":"[ban] alice bob: until 2026-10-28 18:00, griefing"}
```

`content` and `text` are the same sentence, which chat services' incoming webhooks show as
they are. The post goes through `curl`, five seconds at most, on a thread of its own: a
webhook that is down costs nothing. The URL must be `http://` or `https://` with plain
characters.

## Portals between servers

`--portal-to HOST:PORT[/N]` says where a server-managed opening leads; `--trust HEX` takes the
tickets another server signs, `--require-ticket` takes nobody else. A client crossing checks
that the far server's key is the one the link names, through a portal window and through the
slow redirect alike. `/portals` shows both directions.

**Between the rooms of one server** a ticket is always needed, with or without
`--require-ticket`: a room that is not the server's first is joined straight only to look into
it (a portal's window), and gone into only with a ticket the room the player stands in signs for
that room by name -- a ticket for one room is no good at another, though all share the key. The
first room is joined as always. A client older than protocol 127 asks for no such ticket and is
not let in.

### Portals between rooms, built in the world

On a server of several rooms a frame of `portal:frame` (eight frames round an iron ingot) can lead
to a frame in another room, set up in the game:

1. Build a frame standing up in each of the two rooms, the same size (1 to 8 wide, 2 to 8 tall).
   Rooms that load `mods/portal` have frames: the sandbox, the Inferno, the pocket halls.
2. With the `portals` permission (admin), right click one: **other rooms: yes** says it to the
   other rooms. Do the same on the other.
3. The menu of either now lists the other rooms' frames; a click on one links the two, a click on
   the one it leads to lets go. A frame of another size says why it cannot be linked.

Such a portal holds one of its room's 28 mouths only while a player is within 160 nodes of either
end: the server hands the mouths it has to spare to the linked portals nearest a player and takes
them back from the rest, so the hole is empty with nobody about and a world may hold many more
frames than mouths. To spare are the mouths past the world's own (`--portal-to`) and those of its
own a mod has parked (`core.portal_park`): on a plaza sandbox, the seven second ways in and the
pocket doors' mouths not at a door. `/portals` lists each one and the mouth it has now; the log says
`mouths: N given to NAME` and `given back`.

### Rooms started while the server runs

`--rooms-file FILE` names rooms the server does not start with. The file is a `server.conf` with
a `[room NAME]` line before each room's flags, and it needs a server that already has rooms (two
`--room` at least):

```
[room cave]
world-file worlds/cave.world
seed 7
mods games/inferno/mods
```

Such a room takes what comes before the first `--room` on the command line, as the others do, and
then its own flags. It **starts when something leads to it**: a player comes near a portal linked
to one of its portals, a player asks for it by name when joining, or `/room start NAME`. While it
starts the other rooms keep running: it lets them have a turn after each of its mods and each column
its mods generate, so they stand still about a quarter of a second at most. It **saves and stops** a minute
after the last player left it and nobody stands near a portal onto it, or with `/room stop NAME`
when it is empty; a portal that led to it reads "waiting" and starts it again when somebody comes
near. The rooms the server started with never stop before the server does.

`/room add NAME [FLAG [VALUE]...]` writes a room into the file while the server runs (flags with
or without the `--`), `/room remove NAME` takes a stopped one out and leaves its world file where
it is, `/room list` says which are up. All of `/room` is the owner's (`rooms` permission). A
server holds 64 rooms at a time: when every place is taken, a room that is down gives its place to
the one being started, and starts again from its world file when it is wanted. Two rooms cannot
run on one world file.

**A template** is a section whose name ends in a star:

```
[room home-*]
world-file worlds/{name}.world
survival
```

Any room whose name begins that way (`home-anna`, `home-7`) is made from it the first time
something leads to it, `{name}` in the flags standing for the room's name. With no `world-file`
its world is `NAME.world` beside the rooms file, and with no `seed` its seed is made of its name,
so every such room is another world and the same one at every start. A portal linked to such a
room makes it; a player who only names one when joining gets it once its world file is there.
`/room add home-* ...` and `/room remove home-*` write and take out a template; the rooms made
from it are not listed to the other rooms' frames.

**Every player's own room.** The template `home-*` is the one `mods/portal` and `mods/home` use:
a player who built a standing frame one wide and two tall finds "my room" in its menu, and the
frame then leads to the door of a room that is theirs alone, called `home-` and the start of
their key. It needs no permission; saying it of another frame moves the way in there. The game
writes this template itself for a world started from its menu (`rooms.conf` in the world's
folder, with the sandbox's mods and `no-plaza`), and `tools/track.sh` does the same, adding
`no-plaza` to a rooms file of before. A room starts as a platform of 16 by 16 in the void
(`mods/home` turns the ground off: `core.mapgen_core(false)`, `core.mapgen_only("home")`), and
with no plaza the other mods put none of their tables and boxes round it. A room made before
keeps its world: the mod's store says which. A server without the template gives no such rooms,
and the button says so.

**Who may come in** is the owner's, from any room, with `/myroom`: a **blacklist** (everybody
but the names on it, the default, empty) or a **whitelist** (only the names on it), and whether
the players left out may still **look in** through the frame (`/myroom look yes`) or see a red
membrane (`look no`). A player who may look and not go in sees the room in the frame and walks
through the hole as through an empty frame. The rule is kept in the server's shared storage and
held by the server at every frame that leads to the room and at the room itself (a client that
names the room when it joins is refused too); the owner, and whoever has the `portals`
permission, always come in. Somebody inside who is no longer let in is sent out to the spawn.

**The way out** of a player's room whose frame was broken, or moved, while somebody was in it:
`/myroom leave`, said in the room, sends whoever says it to the spawn of the server's first room
(the sandbox), as through a portal; the room tells whoever is inside when its way in is gone.

**Every player's workshop.** The template `workshop-*` is `mods/workshop`'s: `/workshop`, said by
anybody with a key in any room, starts the room `workshop-` and the start of their key and takes
them there (core.room_send starts a room of the file that is down). Only its owner goes in. It is
flat, peaceful, without hunger or weather: where the zones of levels are built, tried and
proposed ([MODDING](MODDING.md#levels-out-of-saved-pieces-modszones)). `/workshop leave` goes back
to the spawn of the first room; any portal frame's menu has "my workshop" (or "leave the
workshop") too. Whoever sets up the server's portals (`portals`, the owner) may come into anyone's
workshop. The title screen's worlds and `tools/track.sh` write the template beside `home-*`, with
the same mods, never survival and without a plaza (`no-plaza`: otherwise the mods would set their
tables and boxes on its floor), and with the worlds' blocks zones are built of (`games/workshop`):

```
[room workshop-*]
world-file worlds/{name}.world
no-plaza
user-mods games/workshop/mods
textures games/workshop/textures
fallback-textures assets/textures
```

Proposed zones wait for an admin on `/page zones`.

### Portals built in the world

Between [friend servers](#friend-servers) that share **portals**, a portal can be built and set
up in the game instead of on the command line:

1. Build a ring of **portal:server_frame** (gold; eight `portal:frame` round a ruby) round a hole
   standing up, 1 to 8 wide and 2 to 8 tall. Anybody may build it; it leads nowhere until an
   admin sets it up.
2. An admin's right click on the frame opens its menu: the name (the field on top; the far
   server knows the portal by it, so it changes only while unlinked), **available to**, one
   button per friend server sharing portals (`[x]` it is offered to that server), and the
   portals those servers offer this one, each a button that connects to it.
3. On the other server an admin does the same: offers its portal to this server. Once both are
   offered, a click on the far one in either menu links them; the other server takes the link by
   itself within seconds. Anybody else's right click only says where the portal leads.

Before a link is asked for, and again on the far server before it takes it: the friend is in
the list, shares portals and was heard from in the last 90 s; the portal is offered to it and
its portal to this server; the far portal is linked to no other; the two servers speak a
protocol in common (the far one's range is in every offer); the two holes are the same size.
A link not taken within a minute comes undone, with the reason in the menu; a server that
refuses one says why, and the asker's menu shows it. Then the client
checks what it always does when it crosses: the far server's key against the friend's key, its
own protocol in the handshake, and the ticket this server signs for the player.

A linked portal is one of the room's mouths (28, shared with `--portal-to`): an opening onto the
other server, crossed on a ticket, and while it is linked the room takes that friend's tickets.

**A link once made lasts**: it is kept in the world file (`farportals` row) with both servers'
signing keys, and holds while either server, or both, are off or cannot be reached -- the
mouth stays, at the address and port the friend had, and opens onto it again when it is back.
It comes undone only when:

- an admin unlinks it, breaks its frame, stops offering it to that friend or resizes it, on
  either side: the other is told at once, or, if it was off, the first time it says it is still
  linked;
- either server's signing key (WORLD.sign or `--ticket-key`) is not the one it was linked under:
  a server whose key changed drops its links when it starts, and the other drops them as soon
  as a line comes from the new key -- which it takes once `/friend add` is given again with the
  same name and the new key (the old key is then forgotten);
- the friend is removed (`/friend remove`).

#### Doing without a check

Three boxes in the menu make a portal do without one check each, for pairings that are easier
to make and keep. Each says a warning when ticked, and the menu keeps it under the boxes:

| Box | Does without | The risk |
|---|---|---|
| do not need the other server online | the friend heard from in the last 90 s | a link asked for while it is off waits for it for ever, instead of coming undone after a minute; the far portals listed are the last ones it said |
| do not need a protocol in common | some protocol spoken by both servers | a player whose client does not speak the far server's protocol is refused at the crossing |
| do not need holes of one size | the two holes the same size | a body coming out of a smaller hole may come out in its frame and be stuck |

Each server checks by its own portal's boxes: for holes of two sizes both portals need the box.
`/portals` lists the frames, what each is offered to and linked with, and the checks it does
without.

The far server is reached at the host its `/friend add` names, with the UDP port it says in its
offers: add a friend under the address players reach it by.

## Friend servers

Two servers that add each other share, over their `--federation` port:

- **bans**: permanent bans by key. A friend's ban holds here until `/unban` lifts it (and then
  stays lifted) or the friend is removed.
- **presence**: who is online, for `/where`.
- **chat**: `/fed`.
- **bags**: one bag for a player on all of them (below).
- **portals**: the portals built in the world each offers the other ([above](#portals-built-in-the-world)).
  A friend added before this share existed (0.11.0-alpha.1 and earlier) is added again (`/friend add` with the same name) to share them.
- **mods**: what a mod says to the same mod on the other (`core.fed_send`): `mods/passport`'s parcels
  and letters. A friend added before this share existed is added again to share it.

Setting up two friends:

1. Start each with `--federation PORT`; the log says `this server's key HEX`, and `/friend list`
   repeats it.
2. On the first: `/friend add second second.example.org:25480 HEX_OF_SECOND`.
3. On the second: `/friend add first first.example.org:25480 HEX_OF_FIRST`.

Each line goes on a TCP connection of its own. The receiver speaks first, with a key made for
that connection alone; the sender answers with one of its own and the line, sealed for the
receiver (XChaCha20-Poly1305, with a key from the two servers' long-term keys and the two
throwaway ones) and signed by the sender's ticket key. The throwaway keys are forgotten at
once, so a line recorded today cannot be opened tomorrow even with both servers' keys: forward
secrecy. A line older than the sender's last, five minutes away from this clock, or from a key
not in the list is dropped.

### One bag

A player's bag lives on one friend server at a time and goes where they go:

- **Through a portal** from a friend: the server they arrive at asks the one they come from,
  which lets go of it (the player there is a window now) and sends it.
- **Walking in** from the menu: the server asks every friend whose copy is newest. The newest,
  if newer than its own, sends it and lets go of it. Newest is the copy that moved between
  friends most often, which needs no clock (only the holder is ever given a higher count); two
  copies that never moved, from before the servers were friends, are told apart by when each
  was kept.
- The one that sent it remembers where it went: a later visit there asks that server first,
  and `/bag` there says so.
- While it comes (a few milliseconds, at most five seconds) the player holds an empty bag, and
  nothing saves over the one on disk. A friend that does not answer in time leaves the player
  with the bag kept here; if the friend's bag comes later after all, it takes the place of
  that old copy, and what the player picked up in the meantime goes into it.
- **Backpacks** (`mods/backpack`) go with their contents. A backpack's contents are kept under
  its number, which each server's mod counts from 1, so the server a backpack comes to gives
  it a number of its own from 100000 up (kept when it comes back to a server where that number
  is free).
- **Things a world does not know** (an item of a mod it does not have) are hidden: kept aside,
  out of the bag, and sent along with it, a hidden backpack with its contents; they come back
  on a server that knows them, into the square they had (a backpack onto the back) or a free
  one. `/bag` says when a player has some.
- **A world with a bag of its own** (`core.own_bag`: the yafps arena, the front, the assault) keeps the one a player
  carries aside while they are in it, untouched, and gives them an empty one of its own for its
  guns; going out, that one is left behind. What they were given there that is not the world's
  (a key won in it) goes out with them, into a free square of the bag they carry; with none
  free it stays behind (the arena's altar gives it again). Only the bag they carry is saved.

## What is kept, and where

In the first room's world file (one store for every room), next to the world:

| Table | What |
|---|---|
| `admin` | One row a thing (`farportals`: the portals between servers and their links): `role`, `ban`, `mute`, `allow` (whitelist), `setting` (whitelist on, maintenance, message of the day, rules), `accepted` (which rules a player accepted), `perm`, `addr` (last address), `friend`, `fedskip` (a friend's ban lifted here), `bagaway` (whose bag went to which friend), `baggen` (how often a bag moved), `hidden` and `packs` (what a player carries that this world does not know, and what its backpacks hold) |
| `admin_log` | Every admin action, start, stop, unclean stop, report, note, warning |
| `sessions` | One row a visit |
| `edits` | Every block a player changed, a month (only with `--block-history`) |

Bags themselves are in each room's world file, as they always were. Beside each room's world file,
two small text files: WORLD.difficulty (its name, none for normal) and WORLD.rules (`name = value` a
line), both written by `/difficulty`, `/rule` and the title menu, read at the start; and WORLD.shape
(`depth top`, from `--world-depth` and `--world-top` when the world was made): move it with the world.

## Limits

- `/mute` recognises a muted player's words by three in a row, whatever the case, the punctuation
  or the quotes round them: a mod that rewords them, or a
  line under six letters, gets through; another player repeating their phrase within the hour
  is held too. A mod that relays words asks `core.is_muted` itself, as `/msg` and `/me` do.
- A friend that stays unreachable while a player plays on with the copy kept here keeps its own
  copy too; whichever moved more often wins the next time the two are compared.
- The client's check that the far server's key is the one a portal names stands behind the
  ticket: a server that is not the one named refuses the ticket before the client ever reads
  its key, so the check only matters for a server that would lie about tickets too.
