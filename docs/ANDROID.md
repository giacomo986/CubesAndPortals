# Android

An arm64 APK of the client, with `cnp_server` and the game's data inside. Started 2026-12-07
(TODO.md OPEN-52): it runs on a phone (below). First released with 0.22.0-alpha.1: the APK is on
the release page next to the desktop packages, uploaded by hand (BUILDING.md, Versions).

## Building it

```sh
tools/dist/package-android.sh            # build-android/dist/cubes-and-portals-<version>-android-arm64.apk
adb install -r build-android/dist/*.apk
```

The first run configures `build-android/` with the NDK. Nothing for Android is in this
repository except `android/AndroidManifest.xml` and the script; the tools are outside it:

| What | Where | Override |
|---|---|---|
| SDK (build-tools 36, platform android-36) | `~/Android/Sdk` | `ANDROID_HOME` |
| NDK 30 | `~/Android/Sdk/ndk/<version>`, the newest | `ANDROID_NDK` |
| JDK 17 (for `apksigner` and `keytool`) and the signing key | `~/dev/CubesAndPortals-android/` | `CNP_ANDROID`, `JAVA_HOME` |

The key is a debug key the script makes the first time. A store wants a release key.

No Gradle: there is no Java. `android.app.NativeActivity` loads `libcnp_client.so`, raylib's
`android_main` calls our `main()`, `aapt2` makes the APK and `apksigner` signs it.

## What is different from the desktop build

- **Android 8 (API 26) and up, arm64 only.** 26 is where AAudio starts. What it costs:
  `getentropy` (28) and `backtrace` (33) are missing, so random bytes come from `arc4random_buf`,
  and there are no stack dumps and no watchdog: a crash is in logcat's tombstone.
- **GLES 3.0.** The shaders stay GLSL 3.30. `gfx_shader_create` rewrites them to `300 es` when it
  compiles them. The portal clip planes become a varying, and the fragment shader discards below
  zero (DESIGN.md 2.4, road B).
- **Data.** `mods/`, `games/` and `assets/` (the files `stage.sh` ships on the desktop) go into
  the APK under `data/`, listed in `data/files.txt`. Each content goes in once: the tree shares
  files by symlink (1480 MB followed, 500 MB of different files), so `files.txt` lists the others
  as `path<TAB>the path holding it`, copied from that one on the phone. The APK is ~165 MB; the
  copy out is ~1.5 GB. Not symlinks: a world's server will not offer a mod's code to clients when
  the mod holds a link out of it, and the shooter's fire stopped working. Hard links are refused
  by Android's app storage. On the first run of each new APK,
  `client/android_boot.cpp` copies them to the app's storage, and `CNP_DATA_ROOT` points
  `core/paths` at the copy. `HOME` is the app's storage, so worlds, options and the player's mods
  live there.
- **The world server** runs as a program, as on the desktop. An APK installs only `lib*.so`
  files, so it ships as `lib/arm64-v8a/libcnp_server.so` with `extractNativeLibs`. It runs from
  the library directory, the one place Android still lets an app exec from.
- **Back to the title** starts the activity again in a new process and ends this one: on the
  desktop it is an exec of itself, which `app_process` cannot do. Quit, and the activity going
  away by Android's hand (back on the title), end the process too, so the next start is clean.
- **What raylib's Android input misses** is made in `client/gfx/keyboard_android.cpp`: the
  characters of the on-screen keyboard (through Java's `KeyEvent.getUnicodeChar`), its keys that
  go down and up inside one frame, taps quicker than a frame, and the jobs that must run on the
  app's main thread (the keyboard, immersive mode, the restart), handed over through a pipe on its
  looper.

## On a phone (Redmi, Mali-G615, Android 16, 2026-12-08)

It runs: the title screen, a new world with its 13 rooms, the touch controls, the keyboard and the chat.

- **First run measures the graphics.** The first world entered steps through five tiers (from a
  third of the screen's resolution, a 64-node view and no clouds, up to full resolution, shadows
  and clouds), times the GPU's frame with `glFinish`, and keeps the best one under 14 ms, then
  logs where a frame goes (`graphics:` in logcat) and saves the options. On the Redmi: tier 1
  22.8 ms, tier 0 18.1 ms, settled on tier 0. Clouds had been ~45% of a frame (before their noise was a texture, 2026-12-26: not measured on a phone since; the middle tiers have light ones. They are an
  option, on the Video page); portals are the largest part left. Everything can be changed on the
  Options page.
- **Text and panels at the screen's own resolution.** The world is drawn at the tier's
  resolution, then the HUD, the menus and the touch buttons over it at the window's
  (`gfx_ui_native`); before, they were drawn at a third of the screen and blown up, a smear. The
  interface size starts on automatic, from the screen's height in mm (the display's density),
  up to 1.5x on a phone: bigger, the hotbar would run under the touch buttons. The title's menu
  moves down, and its cells shrink if they must, to leave the name its band at the top. The mods
  that ship grow their text with it too (`core.hud.zoom`, docs/MODDING.md): each block from its
  own corner, panels no taller than the screen, clicks where the boxes are drawn. While the touch controls are
  up, the top right quarter of a mod's screen is pressed towards the middle, clear of the chat,
  menu and bag buttons (the middle stays, crosshairs with it); the bottom right is not pressed (the
  hotbar is there too): the buttons at the bottom of the column stand higher instead, so a band
  along the bottom right is the mods' (a shooter's weapon and ammo lines).
- **Brightness starts at 40%** on a phone (the Options page's floor): worlds lit by their blocks
  alone, games/yafps above all, were black on a phone's screen. **Gamma starts at 1.5** there
  (1.0 on a PC), on a phone with older options too: it bends the light, lifting the dark and
  leaving the lit nearly as it was. Measured 2026-12-08 at the arena's entry, the picture's mean
  out of 255: 24 at brightness 40% alone, 38 with gamma 1.5 and the arena's new lights and glow.
- **The screen stays on** while the game is open (AWINDOW_FLAG_KEEP_SCREEN_ON, android_boot):
  dimmed after a minute without a touch, the phone took the next touch to wake it and the game
  never saw it ("Play has to be tapped twice", logcat `MiInputDispatcher ... dim state`).
- **Logs:** printf goes to logcat, tag `cnp`. The APK is debuggable, so
  `adb shell run-as io.github.giacomo986.CubesAndPortals cat files/.local/share/cubes-and-portals/worlds/<world>/server.log`
  reads a world's server.
- **Found on the phone and fixed:** the client waited for 12 rooms when there are 13, so on a
  phone it joined before the last room was up. It now reads the count from the server's log.
  Symlinked files and folders were missing from the copy.

## Notes

The first tap after a new install goes to Android: it is the system's one-time notice about
full screen.

## Touch controls

Built 2026-12-08 in `client/gfx/touch_android.cpp`. They turn the fingers into the keys and the
mouse that the game already reads. They are only active in a world with the cursor taken; anywhere
else a finger is a mouse, which is what the menus want.

- **Left of the screen: a joystick** that is centred where the thumb lands, with a dead zone of 35%.
  It gives W, A, S, D; pushed to the rim going forward, it sprints (Shift),
  except in a kart, where Shift is the nitro and has its own button.
- **Right of it: a finger that drags turns the view.** A short tap, unmoved, uses or places (the
  right button). A finger held still for 0.35 s digs or hits (the left button) until it lifts.
- **Buttons on the right edge,** drawn as shapes so there is nothing to translate: jump and down
  (held), fly (only where you may fly), the bag, the menu and the chat. In a kart or a cart the
  fly button is F's **get out** (a door with an arrow), and in a kart a **nitro** button (a
  lightning bolt) left of down, held with the throttle. In a kart fire is the power-up ("left
  click" in the race's text), drawn as a box with a gem in it; with the stick pulled back it
  goes behind. Over the way out, **back to the last checkpoint** (R), an arrow going round. The bag button also closes the bag. The phone's
  back button is Esc.
- **Fire,** the crosshair button above down: the left button for as long as it is held (shoot,
  dig, hit). Dragged, it turns the view too, so the same thumb aims and fires.
- **At a board or a table** (chess, the cards), where the cursor is free: a touch is the left
  button where the finger is, and in the menu button's place is the **right button**, drawn as a
  mouse with its right half filled: it opens the table's menu (draw, resign, the clock, the
  game, get up). The phone's back button is still the pause menu.
- **The keyboard** comes up when a field is typed in (a world's name, the chat) and goes when it
  is left. The chat's line rises above it (Android 11 and up).
- **The hotbar:** touching a slot selects it.
- **Look speed** is the Options page's mouse sensitivity.
- **The catalogue and the camera** (added 2026-12-20, asked for on the forum): two buttons in the row under
  the top one, a grid of four squares for the catalogue (C, where the world allows it) and a camera for third
  person (V).
- **Options > Touch buttons** (only on a phone): each button one at a time, `<` and `>` to go from one to the
  next, with what it does (the same keys as the Controls page: Drop, Swap hands, Backpack, Sprint, Use / place,
  Hide the HUD... or None, which takes it away), the shape it is drawn as ("Its own" follows what it does), its
  size (50 to 200%) and its opacity (10 to 100%), and "Same size and opacity for all". While the page is open
  every button is drawn, the one being changed ringed in yellow, so each change is seen as it is made. Two
  places are left empty for buttons of one's own. A button's place stays where it is, and it shows only where
  its action does something (a nitro waits for a kart, wherever it is). Kept in the options file as
  `touch.<n>.action`, `.icon`, `.size`, `.alpha`; "Default buttons" puts them back.
- **Later:** moving the buttons, as Luanti added in 5.11.
