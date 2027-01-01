# Architecture

*[Leggi in italiano](ARCHITECTURE.it.md) · [Leia em português](ARCHITECTURE.pt.md)*

How the code is made today, and where a new feature goes. The why of the big choices is in
[`DESIGN.md`](DESIGN.md); the why of the small ones is nearly always in the comment at the top of
the file.

## Programs and libraries

```
cnp_client ─┬─ cnp_script ─┬─ cnp_core
            ├─ cnp_net ────┘
            └─ raylib (only under src/client/gfx and src/client/snd)
cnp_server ─── cnp_script, cnp_net, cnp_core      (no GPU, no window)
```

| Target | What it holds |
|---|---|
| `cnp_core` | Everything with neither a socket nor a GPU: voxels, light, mesher, mapgen, physics, portals, registries, items, ECS, media, protocol and the sessions' state machine |
| `cnp_net` | What touches the outside world: the ENet transport, encryption, the chunk codec, `ClientSession`, SQLite (`storage/world_db`) |
| `cnp_script` | The Luau runtime, `ModHost` (a VM per mod), the event bus, the code a world sends to the client |
| `cnp_modpack_lib` | The `.cnpmod` format |
| `cnp_client` | Window, render, input, audio, HUD; local or connected play |
| `cnp_server` | The headless server |
| `tools/` | `cnp_api_gen` (bindings), `cnp_modpack`, `cnp_bake_textures`, `cnp_netshape`, `cnp_clock_skew` |

## Rules the code keeps

- **No raylib above `gfx.h`, `platform.h` and `snd.h`.** It is what keeps the move to sokol open.
  `src/core` never includes anything graphical.
- **No global state per world.** Everything that belongs to a world is in a client `Session`
  (`src/client/main.cpp`), and the `Scene` holds more than one: that is how a portal shows another
  server.
- **The server is the authority, but it does not simulate the physics.** The client moves the
  body and sends a claim; the server **checks** it (`check_move` in `core/physics/movement.h`,
  called from `net/session.cpp`) and corrects. Digging, placing, blows, chests and crafting are the
  server's to decide.
- **A rule is written once.** When client and server have to agree (how long a dig takes, whether a
  box is inside a block, where one is born) the function is in `core/` and both call it.
- **Ids are given in registration order; names travel on the wire and on disk.** The client adopts
  the server's block table; the world file refuses a different table.
- **Media are addressed by content** (`core/media/content_hash.h`): a file's name is the hash of
  its bytes, and the client's cache is one for every world.
- **The engine emits events and has no private game rules.** Protecting an area, replacing a block,
  generating ores: they are mods.

## A map of `src/`

### `src/core`

| Folder | Main files |
|---|---|
| `voxel/` | `chunk` (32³, id + light + facing), `mesher` (greedy, 12-byte vertex with smooth and directional light), `mesh_pool` (meshing on threads), `light` (flood fill of sun and blocks), `raycast`, `dig` (the client side of a dig), `find` |
| `worldgen/` | `worldgen` (stages in order, a column of chunks at a time; `world_hash`), `biome`, `noise`, `spawn` (in front of an opening, on the plaza, or on dry land for a survival world) |
| `world/` | `columns` (which columns are in memory: blocks, then light, then let go), `daylight` (the world's clock; `sky_light_at`: sun and moon for drawing), `modifiers` (ABM/LBM), `node_meta` (what a cell remembers) |
| `registry/` | `node_registry` (blocks), `node_shape` (a block's boxes, turned), `core_nodes` (the engine's blocks), `model_registry` |
| `physics/` | `aabb` (the player's box against the world; `TurnedWorld`, the world as a body that falls another way sees it), `down` (the six ways to fall, and turning from one to another), `player` (the player's movement: input, gravity, collision, step), `movement` (limits and validation), `fall`, `rigid` (boxes that tumble: one Jolt world per ECS world, the blocks round each box as static ground, each box meeting only its own; near a flat portal the hole taken out and the far side's ground put in, `RigidHole`; `core.mob_tumble`) |
| `portal/` | `portal_math` (oblique near plane, clip plane), `portal_traverse` (where a body comes out, facing which way), `portal_clip` (cutting the solids), `portal_tuning` (the six numbers of `config/portal.cfg`, and a flat opening's own, `portal_tuning_of`); `portal_ray` (a line of sight through openings) |
| `item/` | `item_registry`, `inventory`, `container` (chests), `recipe`, `craft_grid`, `item_codec` (on disk) |
| `ecs/` | `components` (Flecs), `health`, `drop`, `mob`, `lua_ecs` (the mods' components and systems) |
| `media/` | `content_hash`, `media_set` (server side), `media_cache` (client side), `png`, `gltf`, `arm_way` (a hand kept out of the body between two clips), `texture_pack`, `face_tiles`, `tile_bake` |
| `net/` | `protocol` (messages, version, handshake), `session` (`ServerSessions`: everything the server does with a peer, without a socket), `client_session`, `interest` (which chunks and in what order), `chunk_codec`, `transport` (ENet), `crypto`, `bytes` |
| `storage/` | `world_db` (SQLite: chunks, chests, bags, metadata, migrations), `column_keeper` (the columns coming in, lit and let go; server and lone client) |
| `ui/` | `panel` (panels declared by mods, layout and hit test) |
| `audio/` `diag/` `math/` | Attenuation and tones; profiler and stack dump; vectors, matrices, frustum |

### `src/script`

| File | |
|---|---|
| `script.h`, `script_luau.cpp` | The border with Luau: VM, quotas, interruption, capabilities taken away before the mod starts, the `script_host` table of functions the engine offers |
| `api.luau` → `api_generated.inc` | The API's signatures, **once**; the C++ glue, `docs/api.d.luau` and `docs/API.md` are generated (`cnp_bindings`) |
| `mod_host` | Loads `mod.conf`, versions and dependencies, a VM per mod, hot reload, `side = server/client/both` |
| `event_bus` | Events with a schema, priorities, cancelling |
| `world_code` | The code a world sends to the client: its name in the media, the package, a narrowed host table |

### `src/client`

| File | |
|---|---|
| `main.cpp` | `Session` (a world) and `Scene` (every world), the mods' host functions on the client side (`make_client_host`), `run_interactive` (local play), `run_network` (connected play), `run_bench`, `run_dual_bench`, `run_soak`, `run_verify`, and `main()` with the flags; the title menu and `serve_world` (a world of one's own, sandbox or survival) |
| `gfx/` `snd/` | The only place that includes raylib |
| `render/` | `world_render` (chunks and atlas), `portal_render` (targets, recursion, `draw_closed`: closed portals' membrane and its opening), `body_render`, `model_render` and `model_store` (glTF), `model_reader` and `model_pictures` (models read and decoded on a thread of their own), `selection`, `mod_pass` (the mods' pass), `shaders.h` |
| `ui/hud.cpp` | Hotbar, bag, panels, dig bar, notices |

### `src/server/main.cpp`

Flags, making the world (the region round the spawn, mods, file), the mods' host functions on the
server side, and the 20 Hz tick: the peers' messages, the mods' and ECS systems' steps, ABMs,
columns generated or read back round whoever is there and let go where nobody is, chunk
streaming by interest, entities, health, time, doors between servers.

**Difficulty** is one number of the room (`ServerState::difficulty`, 0 peaceful .. 3 hard), kept
as `<world file>.difficulty` so the title menu reads and writes it without a server. Peaceful has
two gates only: the natural spawner is skipped and `host_spawn_mob` refuses a kind that `fights()`;
turning it on removes those about. Easy and hard scale the spawn cap and the blow a creature lands
on a player (the hurt callback of `step_mobs`). What a mod does in its own fights (sieges, an
altar's boss) it asks `core.peaceful()` for, and `core.mob_leave` gives a kind's drops with no
creature. The world's **rules** (`core.rule`) are names and values the engine keeps in
`<world file>.rules` and gives no meaning: each mod reads its own.

**The world has no edge.** A column of chunks comes into memory when a session gets within four
columns of it: from the world file if it is there, from the generator if not (core and the mods'
stages, written only inside the column). It has its light when the eight round it have their
blocks, and only then is it sent, saved and swept by ABMs. It leaves after thirty seconds more than
eight columns from every session and from everything on it (stacks, mobs, the mods' things): if
it has its light it is kept in the file, or in memory compressed if it changed and there is no
file, and whoever had its chunks gets `ChunksGone`. These rules are one class,
`core/storage/column_keeper`, used by the server and by the client playing alone; only the hooks
change (which stages, whom to tell).

## How a game runs

**Local.** `cnp_client` generates the world with the same `Mapgen` as the server, loads the mods of
`mods/` into the `Session`, and `run_interactive` runs input, `player_update`, mods, meshing and
render in the same process.

**Connected.** `ClientSession::connect` opens the encrypted connection and sends `Hello`. The
server answers with `Welcome`: seed, the world's hash, features, the mods' channels, the block
table with shapes and models, the movement limits. The client adopts the table, downloads the media
it does not have, loads the world's code unless it refuses it, and from then on receives chunks
(the `Chunk` channel, where `ChunksGone` with those to let go comes too), bodies (`Entity`,
unreliable) and events (`Event`); it sends position claims, digs, placements, blows and clicks.
The channels from `kModChannelBase` (6) up are the mods'.

**Crossing.** A local portal moves the body with `portal_traverse`; the server decides it and
sends a `Teleport` with the exit velocity (`exit_velocity` in `core/net/session.cpp`): the entry
velocity turned by the map, with the energy evened out only between the entry point mapped through
the pair and the exit point, never between the two openings' heights. A portal to another server
uses a signed ticket: the client already has an observer session open on that world (to draw it
inside the opening) and promotes it to the active session. If it cannot, the server sends a
`Redirect` and the client reconnects.

**Rooms.** A server can hold several worlds on the same port (`--room`, protocol 56): each is
`serve_room` on a thread of its own, and the `Router` hands each room its peers' events. One room
at a time holds the common lock (`TurnLock` in `src/server/main.cpp`) and lets it go only while it
waits for the network; the lock is handed on **in the order it was asked for**, and a room behind
on its ticks lets it go once a poll anyway. With a `std::mutex` a busy room (the Inferno making
columns) took it back before the others woke up, and the track's players went unanswered for more
than a second. Each room writes in the log how long it held it at most. A room's mouths (up to 28
since protocol 116) are its ways onto the others.

## How light is drawn

The server works out only the levels 0..15 (sun and blocks, flood fill in `core/voxel/light.cpp`)
and sends them with the chunks; all the rest is the client's, and the game (spawn, `core.light`)
goes on reading the levels and `daylight_at`.

- **Mesher** (`core/voxel/mesher.cpp`): for each corner of a face the mean of the four cells that
  touch there, already through `light_curve` (brightness, not level). The blocks' light is turned
  towards the face: the direction is the flood fill's slope (uphill towards the lamp), full in
  front, 0.6 edge-on, 0.25 from behind (`kGrazing`, `kAway`, `kNormalBias`). That is why the
  snapshot has a border of two cells and not one. A glowing block lights itself.
- **The world's shader** (`render/shaders.h`): sky = sky visibility × (ambient by the face's
  direction + sun × N·L × shadow); then the brighter of sky and lamps, × AO, over a floor of 2%
  (`kLightFloor`).
- **Shadows** (`WorldRenderer::draw_shadows`): an orthographic shadow map round the camera, held
  on the texel grid, with leaves cut out by the atlas's alpha. The main view draws it, and each
  view inside a portal for its own virtual camera, before opening its own target
  (`gfx_shadow_create`: depth only, compared in hardware).
- **Sun and moon** in the clouds' pass; **bodies and things in hand** take the light of their cell
  (`WorldRenderer::cell_light`).
- **Classic** (`set_classic`, Options → Video, Light: classic): the old formula, from the packed light byte the
  vertex still carries; no shadows and no sun.

## How the video settings are chosen

"Test this PC" (`PcTest` and `pc_test_*` in `src/client/main.cpp`) runs on the first start and from
Options > Video. It measures the machine rather than look its parts up in a list.

- **The scene** is always the same: a made-up world as wide as a server ever sends, with hills, trees,
  glass and an opening with the world drawn again inside, and one whole turn of the camera in 3 s.
- **The measure** is the slowest twentieth of the frames, the GPU waited for (`gfx_frame_cost_ms`), with
  vsync and the FPS limit off. It has to fit in 8 ms (`kPcBudgetMs`), half of a 60 FPS frame: creatures,
  other players and the world's own code are not in the scene. On a Radeon RX 5700 at 1920x1080 the plaza
  took 3.7 ms a frame where the scene took 1.9 (2026-12-23).
- **The search** starts at *high*: up while it fits, down until it does. If nothing fits, *minimum*.

| Tier | Resolution | View | Shadows | Portals | Clouds | Storm sky |
|---|---|---|---|---|---|---|
| minimum | half the window | 64 | off | low | off | plain |
| low | two thirds | 96 | off | low | light | plain |
| medium | the window's | 128 | off | medium | light | plain |
| high | the window's | 256 | low | medium | full | plain |
| highest | the window's | 512 | high | high | full | whirling |

The clouds' noise is a texture worked out once at the start (`cloud_noise.h`), and *light* takes 6 samples
through the layer instead of 16. Worked out in the shader, on that RX 5700 at 1920x1080, a sky full of clouds
cost 3.06 ms; read from the texture 0.41, light 0.28. At *high* this test, in a 1728x972 window, went from 2.86 to 1.45 ms
(2026-12-26). *Off* takes the sun and moon with it, being drawn in the same pass.

It never touches display mode, vsync, FPS limit, field of view, brightness or gamma: those are taste.
Nothing is saved until the player accepts, except on the first run, where there is no choice to
overwrite. The `pc_tested` option is written before the first frame, so a driver that crashes on the
test does not meet it again at every start; an options file without that line is from an older version
and its owner is not asked. In a game the test is drawn in the world's place and the connection goes on.
A phone has its own (`tune_frame`, [ANDROID.md](ANDROID.md)). The results are in the log, under
`graphics test:`. Try it on the real display only: a nested X server (Xephyr) draws in software and its
numbers mean nothing.

Where the choices come from: a hardware benchmark that sets scalable quality levels ([Epic](https://dev.epicgames.com/documentation/en-us/unreal-engine/scalability-and-device-profiles-in-lyra-sample-game-for-unreal-engine)); the same
demanding scene every time, frame rate uncapped, under two minutes ([Tom's Hardware](https://www.tomshardware.com/news/what-makes-a-good-game-benchmark)); shadows given up first and
resolution last ([GetRightPC](https://www.getrightpc.com/blogs/performance-and-optimization/graphics-settings-lower-first)). The 8 ms, the tiers and the slowest twentieth are this project's own numbers.

## Traps already fallen into

Each of these was a defect found in play, and each rule below is what keeps it from coming back.
When a change touches one of them, check it the way the line says.

- **The GPU sees the world round an origin near the eye.** Far out a float has few bits under the
  point (a 16th of a node at a million), and a vertex taken through a view that subtracts a
  million from it zigzagged; shadows came out in steps. `gfx_view_set` takes a render origin from
  the view (the eye rounded to 4096, 0 near the middle) and uploads `uView * T(O)`,
  `T(-O) * uModel` and the clip planes moved by it (`client/gfx/gfx.h`). So a shader takes a world
  point to `uView` only through `uModel`, and a world-space uniform a renderer computes itself
  (a centre, an eye, a box, a matrix) is moved with `gfx_rel_point` / `RelView` after
  `gfx_view_set`. Check: `/tp 100000 1000000`, block edges straight and shadows smooth
  (2026-12-07).
  A camera's view is made with `view_look_to` (eye in doubles): its exact twin round the origin
  is noted and used in place of the float view's translation. A portal's camera, clip planes,
  oblique plane and quads are worked from the openings' centres, exact at any distance. Check:
  an opening near the spawn onto one a million out shows what one onto x 192 does.
- **A place is a double everywhere but on the GPU.** `Vec3` is double; so are bodies, creatures,
  drops, the interest window, Jolt's bodies (`DOUBLE_PRECISION`, shapes float round their body),
  every position on the wire (`f64`, protocol 135) and a coordinate a mod passes or gets (the
  `pos` type of `script/api.luau`). `Mat4` stays float for the GPU and carries its translation
  exact in `Mat4::t`, believed only while it still rounds to `m[12..14]`: `mat4_translate`,
  `mat4_multiply`, `mat4_invert` and `mat4_look_to` keep it, `gfx_model_set_exact` and
  `RelView::place` use it. A new float holding a place, or a model set with `gfx_model_set` from a
  built matrix, brings back the 16th of a node. Check: `-Wfloat-conversion` over a changed file,
  and a walk and a portal crossing at `/tp 1000000.5 50 1000002.5` (2026-12-07).
  The warning does not see two ways back in: an explicit `(float)` on a coordinate (a mod's x,
  a block's `c.x + 0.5f`), and an int added to a float (`x + 0.5f`), both rounding to 8 nodes at
  1e8; nor a key packing 21 bits of an absolute coordinate (use `Cell` + `CellHash`). Check also:
  `grep -rnE "\(float\)\s*[a-z_.>-]*(x|z)\b" src` and `-Wconversion` for int to float.
- **A frustum is cut round a point near the eye.** Planes pulled out of a float view-projection
  far out lose everything to cancellation (the near plane's normal is a difference of two numbers
  near 1): at 8.7e7 every chunk was culled one frame and drawn the next, the sky showing through.
  `view_proj(projection, view)` (`core/math/frustum.h`) builds the product round the eye rounded
  to a node, from the view's exact translation; `frustum_from`, `ViewProj::apply` and the tests
  take points less that origin in doubles. Every frustum, opening rectangle and portal score goes
  through it, never through `mat4_multiply(projection, view)`. The clouds' noise is periodic
  (a 1280-node texture that repeats; whirls and drift wrap at 56320 nodes, on the CPU in doubles),
  so its input stays small. Check: `/tp 12346500.5 60 -87653500.5`, turn round: chunks drawn
  never 0, clouds soft (2026-12-07).
- **rlgl unbinds our shader behind our back.** `rlSetBlendMode` on a change of mode first draws
  raylib's own batch, and if that batch holds anything (debug text, 2D) it ends with
  `glUseProgram(0)`: the next draw goes out with no program and lands nowhere. `gfx_state_set`
  binds `g.current_shader` again after it. Any new call into rlgl that may flush its batch
  (`rlDrawRenderBatch*`, `rlSetBlendMode`, `rlSetShader`) between binding a shader and drawing
  must do the same. Symptom: glass (the translucent pass) missing in some scenes and not others,
  directly and through portals (2026-11-02). Check: the test chambers' glass with F3 on, and
  `tools/portallab.sh` `/lab view`.
- **A turn waits with its block.** `core.set_facing` on a column not taking writes yet is deferred
  and checked when it is put in, on the block that is there then -- never against the cell as it is
  before (the air a door replaces). Symptom: doors and track pieces turned the wrong way now and
  then. Check: the server log of `tools/track.sh` on fresh worlds has no "is not a turn".
- **A crossing has one point of the body.** The FEET through a floor (they reach it first), the
  EYE through a wall and a ceiling (`crossing_point`, `core/portal/portal_traverse.cpp`). Measured
  at the feet, a ceiling took the head 1.6 into the block first. Check: `/lab head`, a jump under
  the roof crosses.
- **The exit continues the picture.** `exit = trigger + view` (config/portal.cfg) is right for a
  crossing by the eye. Out of a floor into a wall the eye is still its height above the plane, so
  the exit is where the image had it, as far back as a body fits in the opening's node. Check: the
  jump between where the opening showed the eye and where it is put -- 0.01 wall to wall, 0.92
  floor to wall (the rest is wall); a change that raises either is a regression.
- **Between two horizontal openings the heading is kept** (`portal_carry_look`): only the tilt
  follows the map, and the roll settles back level (`settle_roll`, eased, 0.25-0.6 s). The look
  is never turned on foot after a crossing; only the horizon is. Check: `/lab bounce`, the yaw
  stays what it was on every crossing.
- **A kart put down moving has its wheels turning.** A crossing or a correction makes the
  chassis again (`make_vehicle`, client and server alike); its wheels and engine start at the
  chassis's speed. Standing still, they braked a kart at 23 m/s by 2 m/s and dipped its nose
  (2026-11-30). Check: `physics_box_test`, "a kart put down at speed".
- **A fast body asks to cross with where its step went through.** A mouth's crossing sends a
  pose the far world checks against the opening's depth (`in_portal_bounds`, 1 node for a frame).
  A kart at 25 m/s and 13 fps ends its step 1.9 m past the plane and was refused at frame A;
  the client walks the pose back along the step into the opening (2026-11-30). Check:
  `tools/track.sh --fresh --lap inferno:2`, no "refused us" line.
- **Every push the server sends is allowed first.** A knock (`net::Push`) goes with
  `sessions.launch`: a kart's client puts its chassis down at the knock's speed, and a put faster
  than the server's own kart is refused. A creature's blow sent it alone, and a kart stuck at a
  wall among creatures was corrected at every blow (2026-11-30). Check: every `net::Push{` in
  `src/server/main.cpp` has a `launch` before it.
- **A bot's kart is pushed, never put down, and parted by the mod, not the engine.** `core.craft`'s
  `"kart"` wraps a player's kart (vehicle.cpp). Put down again to be pushed (vehicle reset), it
  stood upright and fell off the ring's wall; `vehicle_push` adds to the chassis as it rides. And
  machine.cpp's footprint, a box level on the ground, threw karts off loops: the engine neither
  parts a kart machine nor pushes a player out of one, track_game's `bumps` does, along the road
  when a kart is tipped (2026-11-30).
  Check: `tools/track.sh --fresh --lap ring::bots`, few "put back" lines in the server log.
- **A mod's table of block ids is filled again at `core:world_ready`.** A mod that looks up
  another mod's blocks by name at load (`core.node_id`) gets 0 for one registered by a mod loaded
  after it. track_game's road table was empty in the Inferno's room (inferno_track loads later):
  every kart there was off the road, a bot was put back over and over and a player's put-back
  never found a road (2026-11-30). Check: a bot race on the Inferno track, no "no road near".
- **A checker that says nothing has to have run.** `tools/typecheck.sh` counted the lines with
  "TypeError" in them; after a Luau update the checker refused the `--definitions` option, printed
  its usage, and the script said "0 type errors" for eight days (2026-11-22..30) while an
  undeclared global went into track_game. Now the checker's own complaint stops it (exit 2), and
  the 27 errors it then found are fixed. Check: `tools/typecheck.sh` on a file with
  `local x = NOT_A_THING` names "Unknown global".
- **A kart held to a loop at any speed is a bot's, never a player's.** `Player::wall_at_any_speed`
  (vehicle.cpp, the wall-ride hold from a crawl) is set by `core.craft`'s `"kart"` only; it is not
  sent, and the server replaying a player's kart has it false. Set on a player it would be a kart
  the server corrects all the way round every loop.
- **A remote body is drawn on the server's clock.** `glide` (client `main.cpp`) runs through the last
  places said at the ticks they were said of, 0.06 s behind, never at the moments they arrived: by
  arrivals a body at an even pace was drawn 23-33% uneven (2026-12-26). What a world draws around a
  creature asks `core.mob_pos`, which gives the place drawn, not the last one said; what a mod sends
  a place of every tick is drawn with `passo.luau` (wasteland), not run after with an exponential.
- **A player is said where they have got to by the tick.** Claims and ticks are both twenty a second
  on two clocks: `entities_for` carries each player on from their last claim by its velocity
  (`Session::pace`, 0.15 s at most, never into a solid block), and whoever drives says when the claim
  was true by the steps driven (`DriveShadow::own_at`): one read late by a busy server is not half a
  metre off. Before, a tick in ten saw a buggy still and the next saw it jump.
- **An opening's centre is the middle of a node.** Along its front, `Portal::center` is a node's
  centre and the picture is on that node's far face (`plane` in `config/portal.cfg`). A centre on a
  node boundary puts the opening half a node out of the wall and the picture half a node into it:
  the front's doors stood so until 2026-11-08 and were not seen through properly. For a recessed
  opening, clear that node and give the wall behind it a block. Check: the gallery's two doors.
- **A window is for the eyes only** (`Portal::view`, `core.portal_window`, protocol 120). `view` 1
  is looked through, 2 is what it looks out of and is drawn from nowhere; neither is crossed by a
  body or a creature nor holds a floor exemption. The server sends all of what the far end is as
  wide as (`PlayerInterest::Window::radius`, and the bodies in `entities_for`); the client gives a
  window a `PortalLink` and no place in `linked_openings`. Check: from under the far end of the
  front's miniature the sky is empty, and standing on the gallery's glass over it holds the body up.
- **A portal gun's opening is flat** (`Portal::flat`, `core.portal_flat`, protocol 138). The
  doorway of `config/portal.cfg` glues its two ends `view` (a node) apart from where it draws them,
  so the node of space in front of the far end is never in the picture, and a body was cut at the
  back of the doorway, where it never got to: a cube pushed into a portal went in whole and came
  out whole (2026-12-20). A flat opening has image, map, cut, copy, crossing and exit on one face
  at both ends: `portal_tuning_of` works its six numbers out of where the face is (`plane` and
  `trigger` 0.5 - f, `exit` 0.5 + f, `view` 2f, `clip` 0) and every formula stays the same; the
  exit out of one is the map's mirror (`portal_traverse`), and so is a tumbling box's
  (`cross_mobs`, when its middle passes the face). Nothing stands between a camera and the image
  any more, so the image is a box 0.25 deep behind the face, the far place on all its faces
  (`build_opening`, Lague's thick screen); else the frame before a crossing showed the hollow node.
  Each is the face of the node its centre is in, on its front side: chambers' gun portals stand
  0.4 into the wall, so the face is the wall's. What a pass draws is cut and carried like a body
  (`core.render.model`; a `"field"` or `"aura"` is cut at the face as well, see below), and a box
  near one has the hole taken out of its ground and the far side's ground, in front of the far
  face, put behind this one by the map (`RigidHole`, as Valve's Portal builds a portal environment
  in `CPortalSimulator`); each box meets only its own ground (`OwnGround`, a Jolt group filter; so
  `rigid.cpp` is built without RTTI, as Jolt is), and slides over the joins
  (`mEnhancedInternalEdgeRemoval`). Not done: what comes out of the far end pushes no other box
  there (Valve's shadow clones). Check: `tests/portal_math_test` "flat openings"; in chambers 04 a
  cube pushed into the blue comes out of the orange, one left half in rests with a half out of each,
  and a cube held up to the blue is held out of the orange (`core.portal_ray`).
- **Seen through a flat opening before the server says so, and in the right order** (2026-12-20).
  The server decides a crossing a claim after the step and answers as late again: for those
  frames the eye was a quarter node inside the panel, then lurched forward. `through_before_told`
  (client) draws the frame from where the opening's image has the eye as soon as the point that
  crosses (`portal_crossing_point`: the eye, and for a flat floor the eye too, not the feet) is
  past the trigger inside the hole; mods asking where the player is in those frames
  (`core.player_pos`/`player_look`) get the mapped place (`Scene::eye_through`), so a held cube is
  not drawn at the old eye. It holds whatever other worlds the room's mouths lead to: a guard on
  `links_elsewhere()` left it off in every room the track's doors lead out of, the flash of a huge
  cube at every crossing in play and in no test. On arrival `ahead_of_crossing` keeps the
  image's place, even in the wall round a flat wall hole, which `portal_traverse` allows (a ring
  of `SolidExemption`); the server's `floor_exemptions` reach 2.5 under a flat floor. Every pass,
  the eye's (`render_frame`) and each opening's picture (`render_into`): world, bodies, mods'
  models, translucent, openings, **then light** (`core.render.fx`, `Scene::later_fx`,
  `PortalRenderer::set_after_openings`): light writes no depth, and an opening drawn after it
  covered it. A field half through is cut per pixel on its sphere inside the hole only
  (`FxRenderer::Cut`), and its billboard is pulled toward the camera no further than the kept
  side, or the picture's near plane ate it. The player's own body shows through openings
  (`Scene::own_part`), never its copy round the eye. Check: chambers 04 with the gun, walking
  into the orange with a cube held, under `tools/track.sh`: no frame with the cube at the eye;
  the field whole before a portal, half through and in the picture.
- **Small bodies keep their box under the feet.** `body_box` lifts the box by at most
  `height - min(0.1, height/2)`; the old "height - 0.1" went negative under 0.2 high and hung the
  box 8 cm below the feet. A creature is never under 0.01 × 0.01 (`size_mob_kind`, the client's aim
  box too). A scaling opening smaller than a door has every depth that much smaller
  (`portal_depth_scale`: doorway, image plane, viewpoint, clip, trigger, exit), or a shrunk eye
  stands inside a tube eight times as deep as the hole and sees sky. Its exit fits the body at
  its new size inside the far hole: a sixteenth a hair off centre came out of the garden's door
  half in the hedge, stuck; and the client's `ahead_of_crossing` puts the body where the image had it, from the feet
  before that frame's step (already taken by the new body's numbers, which arrive just before
  the crossing), unless it does not fit there. Check: `/lab tiny`, the garden's ants on the grass, out of G off centre and back.
- **A scaling pair takes only a body it can size.** One that would put a player's scale outside
  1/32..4 (`kMinBodyScale`, `kMaxBodyScale`) does not cross it: the place would be the pair's and
  the size the limit's. Check: a jump on the garden's glass case stays on the glass.
- **The sky's rays undo the projection and the view separately.** `kWaterSkyVS` applies
  `inverse(uView)` to `inverse(uProjection) * point`. `inverse(P * V)` shook the clouds by 0.82
  node at 1/16 as the eye moved; this leaves 0.0000 in the same float check.
- **No oblique near plane nearer than the near plane.** `portal_oblique_near` gives up when the
  virtual camera is closer to the destination's clip plane than its own near plane: an oblique
  plane that close squeezes the depth range and the far side comes out striped, leaves and sky in
  rows. All that lies between is cut by the near plane already. A pair that scales down puts the
  camera that near for a sixteenth of a node of the walk at its big end, and frames fell in it
  (the garden's door, "the image flashes", 2026-11-07). Check: the garden's door with the eye
  40.016..40.04 (its front face is 40), no stripes; `portal_continuity` 0 pixels.
- **Physics is written with y up, and a body that falls another way is moved into a turned world**
  (`core.body_gravity`, protocol 142, 2027-01-01). Inside a `TurnedWorld` its down is -y again, so walking,
  ledges, ladders and ropes know nothing of it. A question about where a body fits, stands or hangs takes a
  `TurnedWorld`, never a `World` and a `feet.y - 1`; a box in the world is `body_box_down`. Client and server
  change down at the same claim, the first one sent under the new rules (`Session::down`): changed as soon
  as it was asked, the two measured one body two ways. Whatever puts a body somewhere (`teleport`, a bed, a
  seat, a ride) calls `stand_upright`, as the place it has is good for somebody upright; a portal does not.
  And an eye is never feet + 1.62: `net::eye_at`, `core.player_eye`. Check: `ctest -R "down|session"`, and
  test chamber 19 from door to door.
- **A fall ends when the body touches ground, and `v.ground` says so** (`movement.cpp`). It used to end when the
  body stopped going down, and before that came the question "is it at a ledge?": the edge of the very floor
  landed on answered yes, so from 0.9.0 to 2027-01-01 no landing on flat ground hurt anybody, and no test fell on
  one. Anything new that moves a body down without a fall says so to `FallWatch` (`fall_reset`, `fall_lift`,
  `fall_carry`). Check: `ctest -R session`, and the server's log, `fell N nodes, N points`.
- **A portal's mouth outlives the last player near it by three seconds** (`kMouthKept` in
  `src/server/main.cpp`). Whoever goes through is for a moment in neither room; given back at once, the
  mouths of both were taken away and made again, and the door just come out of opened a second time
  (2026-12-31). Check: into the house and back, the door stands open.
- **Nothing reads a file on the thread that draws.** A model is found, checked, parsed and its pictures
  decoded by `model_reader`; the card gets them a strip at a time. A limit of 3 ms a frame had not helped,
  being looked at between one model and the next, and one model took up to 230. Measure the longest frame,
  not the average: the house's door went from 4 to 102 fps in its worst half second, and from 242 to
  some 16 ms in its longest frame (2026-12-31).
- **The shortest way between two poses may be through the belly.** Clips are blended for 0.2 s by the
  shortest turn, which from the hip to a raised pick is across the body. `arm_way` measures trunk and arms as
  a model is read and, as a blend begins, finds the smallest way round. Do not mend it clip by clip: it is
  not in the clips. Check: `ctest -R arm_way`; `cnp_arm_way_test --all` lists the ones left.
- **A dedicated scene before a guess.** `tools/portallab.sh` builds portal cases where every
  number can be read (sunlit, no other mods). When a defect shows in a game but not there, the
  difference between the two is the cause: list it before changing anything.

## Where a feature goes

| What | Where |
|---|---|
| A new Lua function | Its signature in `src/script/api.luau`; the host function in `src/server/main.cpp` and, if it is wanted locally too, in `make_client_host` of `src/client/main.cpp`; two lines in `docs/MODDING.md` (and `MODDING.it.md`, `MODDING.pt.md`). `docs/API.md` regenerates by itself |
| An engine event | The schema among the engine's events (`define_core_events` in the client, the event table in the server's `main()`) and the `emit` where it happens |
| A game rule | First ask whether it can be a mod. If it is the engine's: the function in `src/core/`, called by the server (`net/session.cpp`) and by the local client |
| A network message | A struct with `encode`/`decode` in `core/net/protocol.h`, `kProtocol` +1 with a line saying what changes, handling in `net/session.cpp` and `net/client_session.cpp`. A decoder must refuse truncated input: the `protocol` test tries it |
| Saved data | `core/storage/world_db`, with `kWorldSchemaVersion` +1 and a migration from the previous format (the `migration` test) |
| Content (blocks, items, mapgen, mobs) | A mod in `mods/`, see [`MODDING.md`](MODDING.md) |
| Graphics | `src/client/render/`, through `gfx_*`; if a new primitive is needed, in `gfx.h` and `gfx_raylib.cpp` |

## Mods the game includes

| Mod | |
|---|---|
| `spike` | The M0 spike's mod: blocks, a portal that moves |
| `beacons` | Pulsing glowing pillars, with the `os` capability |
| `guard` | Protects the portals' plaza by cancelling `core:pre_place` |
| `palette` | Twenty coloured blocks and a brush |
| `console` | A panel declared in Lua |
| `chest`, `craft`, `tools` | Chests, recipes, tools with level and hardness |
| `steps` | A slab, a stair and a block drawn as a model |
| `timber` | Logs that turn, rungs on the clicked face, moss with ABM/LBM |
| `cave`, `ore`, `trees`, `lakes`, `ruins` | Joined caves, ores, trees, lakes and ruined towers as mapgen stages, a column at a time |
| `marks` | Golden signs over whoever has a quest to give (!) or its next step (?): other mods say who, by the event `marks:mark` |
| `depths` | Abandoned mines and crypts underground, planned by region and built a column at a time |
| `portal` | Portals built of blocks: a frame of `portal:frame` round a hole of air, standing or lying, opens an opening; right click on the frame for the menu |
| `furnace` | A furnace: coal smelts raw ore into ingots, sand into glass, and food; it keeps the smelting's experience and gives it to whoever opens it (`furnace:xp`) |
| `creative` | A creative inventory on a panel, key C (`side = both`); it asks the `creative` permission |
| `doors` | Two-block doors, also for whoever finds a way (`core.find_path`) |
| `mobs`, `robot` | Zombies, skeletons, the robot that is the player's body |
| `animals`, `pets` | Pigs, cows, sheep, chickens (food, wool, eggs, leather, breeding); cat, dog, fishing rod |
| `armor` | Sixteen pieces of armour in the four worn slots |
| `infernoportal` | Obsidian and the Inferno's portal built by hand |
| `farm` | Hoe, tilled soil, wheat in four stages, bread, melon and pumpkin stems |
| `bed` | Bed: respawn; at night you lie down and with everybody in bed it is dawn, not with monsters near (`core.player_spawn`, `core.set_time`, `core.monsters_near`) |
| `screwdriver` | Screwdriver: turns a block already placed (`core.node_turns`) |
| `compact` | Blocks of nine ingots, gems or dusts |
| `cinnabar` | Dust, lever, button, torch, repeater, comparator, lamp, pistons, observer, hopper; the circuit is solved in Lua with a queue of delayed changes |
| `torches`, `cane` | Torches; sugar cane on the banks, paper, books |
| `hunger` | Hunger with saturation and exhaustion, a bar the mod draws (`side = both`) |
| `enchant` | Experience and an enchanting table with a random draw and a hint (`side = both`) |
| `falls` | Cushioned boots, which make any fall free, and the rule `fall_damage`; linked into the worlds made of jumps, which put them on whoever comes |
| `gravity` | Panels one walks on up a wall and across a ceiling, and boots that make a wall a floor (`core.body_gravity`); the test chambers have it too, by a link to the same folder |
| `gates`, `keys`, `grave` | The worlds' doors (on the plaza, or in a survival world the scattered sites and their mouths); the seven keys, the slots and the level protocol behind the sites; the bag's grave in a world without a plaza |

A world with a way of playing of its own is in `games/<name>/`, with `mods/` and `textures/` to
hand to the server (`worlds/` stays ignored: it is where a game leaves its saves). `games/yafps`:
the previous fork's FPS arena, rewritten -- `yafps_core` (blocks, the arena as a stage, movement)
and `yafps_game` (`side = both`: targets, the blow decided by the server, HUD). `games/track`: the
timed kart track. `games/inferno`: scoria caverns, lava, fortresses, brutes, wraiths and cinders.
`tools/track.sh` serves them all from one server, as the sandbox's rooms.
