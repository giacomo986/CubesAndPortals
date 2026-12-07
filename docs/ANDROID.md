# Android

An arm64 APK of the client, with `cnp_server` and the game's data inside. Started 2026-12-07
(TODO.md OPEN-52): it builds and signs; it has not yet been run on a phone.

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
  the APK under `data/`, listed in `data/files.txt`. On the first run of each new APK,
  `client/android_boot.cpp` copies them to the app's storage, and `CNP_DATA_ROOT` points
  `core/paths` at the copy. `HOME` is the app's storage, so worlds, options and the player's mods
  live there.
- **The world server** runs as a program, as on the desktop. An APK installs only `lib*.so`
  files, so it ships as `lib/arm64-v8a/libcnp_server.so` with `extractNativeLibs`. It runs from
  the library directory, the one place Android still lets an app exec from.
- **Back to the title** closes the app. On the desktop it is an exec of itself, which
  `app_process` cannot do.

## Not done yet

1. Run it on a phone: the title screen, then a world. Shader errors show in `adb logcat`.
2. Touch controls (design below, not agreed).
3. Size: 165 MB today. Play takes 150 MB in the APK, more as an asset pack.
4. Lighter render profiles for mobile GPUs, after measuring.

## Touch controls: proposal

The design comes from what works in other games. The commonest layout splits the screen in two:
a joystick on the left half, dragging on the right half to look.

- **Left half: a floating joystick.** It is centred where the thumb lands, not fixed, with a small
  dead zone. Pushed to the edge, it runs.
- **Right half: drag to look.** It follows every frame the finger moves, with its own sensitivity
  in Options.
- **Tap and hold, where the finger rests:**
  - short tap: use or place;
  - long press: dig or hit.

  Luanti does this, and has made the opposite configurable per game.
- **Few buttons, at the right edge:** jump (held to fly or swim up), crouch, inventory, chat and the
  menu. Fewer buttons are better: each one covers the world.
- **Later:** an editor to move the buttons, as Luanti added in 5.11.
- **A keyboard, mouse or gamepad** works as on the desktop. raylib passes them through.
