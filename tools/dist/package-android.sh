#!/bin/sh
# An arm64 APK of the client, with cnp_server and the game's data inside
# (docs/ANDROID.md). No Gradle: there is no Java to compile, so aapt2 makes the
# APK, the libraries and data go in as they are, and apksigner signs it.
#
#   tools/dist/package-android.sh [build-dir] [out-dir]
#
# The build directory is configured with the NDK the first time. Where the
# tools are (all outside this repository):
#   ANDROID_HOME  the SDK, default ~/Android/Sdk; build-tools and android-36 in it
#   ANDROID_NDK   default the newest $ANDROID_HOME/ndk/*
#   CNP_ANDROID   default ~/dev/CubesAndPortals-android: jdk/ and the signing key
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
BUILD="${1:-$ROOT/build-android}"
OUT="${2:-$BUILD/dist}"
SDK="${ANDROID_HOME:-$HOME/Android/Sdk}"
NDK="${ANDROID_NDK:-$(ls -d "$SDK"/ndk/* 2>/dev/null | sort -V | tail -1)}"
EXTRA="${CNP_ANDROID:-$HOME/dev/CubesAndPortals-android}"
TOOLS="$(ls -d "$SDK"/build-tools/* | sort -V | tail -1)"
JAR="$SDK/platforms/android-36/android.jar"
export JAVA_HOME="${JAVA_HOME:-$EXTRA/jdk}"
export PATH="$JAVA_HOME/bin:$PATH"
for f in "$NDK/build/cmake/android.toolchain.cmake" "$TOOLS/aapt2" "$JAR" "$JAVA_HOME/bin/keytool"; do
    [ -e "$f" ] || { echo "package-android.sh: missing $f (docs/ANDROID.md)" >&2; exit 1; }
done

VERSION="$(sed -n 's/.*kEngineVersion = "\([^"]*\)".*/\1/p' "$ROOT/src/core/version.h")"
CODE="$(git -C "$ROOT" rev-list --count HEAD)"   # only ever grows, as Android wants

[ -f "$BUILD/CMakeCache.txt" ] || cmake -S "$ROOT" -B "$BUILD" -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" \
    -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=26 -DCMAKE_BUILD_TYPE=RelWithDebInfo
cmake --build "$BUILD" --target cnp_client cnp_server

STAGE="$BUILD/apk"
rm -rf "$STAGE"
mkdir -p "$STAGE/assets/data" "$STAGE/lib/arm64-v8a" "$STAGE/res/mipmap"
STRIP="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-strip"
"$STRIP" --strip-debug -o "$STAGE/lib/arm64-v8a/libcnp_client.so" "$BUILD/src/client/libcnp_client.so"
"$STRIP" --strip-debug -o "$STAGE/lib/arm64-v8a/libcnp_server.so" "$BUILD/src/server/cnp_server"

# The data a desktop release has beside its programs, and the list
# client/android_boot.cpp copies it out by. The first line changes with every
# APK, so a new one always copies afresh.
#
# The staged tree shares files by symlink (a character's model in every game
# that wears it): followed, it was 507 MB of files of which 123 MB differ. So
# the APK holds each content once, and files.txt lists the others as
# "path<TAB>the path holding it", which become hard links on the phone
# (android_boot.cpp: a symlink out of a mod keeps its code from being offered).
"$ROOT/tools/dist/stage.sh" "$STAGE/staged"
python3 -I - "$STAGE/staged" "$STAGE/assets/data" "# $VERSION $CODE $(date +%s)" <<'PY'
import hashlib, os, shutil, sys
src, dst, head = sys.argv[1:4]
first, lines = {}, [head]
paths = sorted(os.path.relpath(os.path.join(r, f), src)
               for r, _, fs in os.walk(src, followlinks=True) for f in fs)
for p in paths:
    with open(os.path.join(src, p), 'rb') as f:
        h = hashlib.sha256(f.read()).hexdigest()
    if h in first:
        lines.append(p + '\t' + first[h])
        continue
    first[h] = p
    os.makedirs(os.path.dirname(os.path.join(dst, p)), exist_ok=True)
    shutil.copyfile(os.path.join(src, p), os.path.join(dst, p))
    lines.append(p)
with open(os.path.join(dst, 'files.txt'), 'w') as f:
    f.write('\n'.join(lines) + '\n')
print(f'data: {len(paths)} files, {len(first)} kept, the rest links')
PY
rm -rf "$STAGE/staged"

cp "$ROOT/tools/dist/icon.png" "$STAGE/res/mipmap/icon.png"
sed -e "s/@VERSION@/$VERSION/" -e "s/@CODE@/$CODE/" "$ROOT/android/AndroidManifest.xml" > "$STAGE/AndroidManifest.xml"
"$TOOLS/aapt2" compile -o "$STAGE/res.zip" --dir "$STAGE/res"
"$TOOLS/aapt2" link -o "$STAGE/base.apk" -I "$JAR" --manifest "$STAGE/AndroidManifest.xml" \
    --debug-mode --min-sdk-version 26 --target-sdk-version 36 -A "$STAGE/assets" "$STAGE/res.zip"
( cd "$STAGE" && zip -qr base.apk lib )

# --debug-mode above: `adb shell run-as` reads the app's files (server.log).
KEY="$EXTRA/debug.keystore"   # ponytail: a debug key and a debuggable APK; neither for a store
[ -f "$KEY" ] || keytool -genkeypair -keystore "$KEY" -storepass android -keypass android \
    -alias cnp -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Cubes and Portals debug" >/dev/null
mkdir -p "$OUT"
APK="$OUT/cubes-and-portals-$VERSION-android-arm64.apk"
"$TOOLS/zipalign" -f -p 4 "$STAGE/base.apk" "$STAGE/aligned.apk"
"$TOOLS/apksigner" sign --ks "$KEY" --ks-pass pass:android --ks-key-alias cnp --out "$APK" "$STAGE/aligned.apk"
echo "$APK ($(du -h "$APK" | cut -f1))"
