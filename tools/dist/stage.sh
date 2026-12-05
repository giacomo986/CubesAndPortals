#!/bin/sh
# The files every release carries beside its programs, under the names
# core/paths.h looks for: this layout IS the contract with it. Each
# package-*.sh copies its own binaries and then calls this.
#
# usage: stage.sh <directory>

set -eu
DEST="$1"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

mkdir -p "$DEST/assets"
# Only what git does not ignore: a server run inside mods/ or games/ leaves
# keys, worlds and logs there, and a plain cp -r shipped them (0.11 local build).
if git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1; then
    (cd "$ROOT" && git ls-files --cached --others --exclude-standard -- mods games | tar -cf - -T -) \
        | tar -xf - -C "$DEST"
else
    cp -r "$ROOT/mods"  "$DEST/mods"
    cp -r "$ROOT/games" "$DEST/games"
fi
# Not assets/models: it is somebody else's art, kept out of the repository
# (.gitignore); the game reads it when it is there, or from --models.
for d in textures sounds lang; do
    cp -r "$ROOT/assets/$d" "$DEST/assets/$d"
done
