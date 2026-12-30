#!/bin/bash
# tools/casa/fai.sh [STEP...]: the photographic house (games/casa), from Poly Haven's CC0 models to the game's.
#
#   prendi    the furniture, surfaces and sky are downloaded (lista.txt)
#   scena     tinte.py's colours, then Blender builds the room: a.blend; and nothing may be left in the air
#   prepara   one mesh a group of things, with room for its light: b.blend, e/*.npz
#   cuoci     Cycles works out the light: colour atlases, the day, the evening, the mask of what is covered
#   monta     Python (numpy, scipy, Pillow, OpenEXR, oidn) cleans it and writes the models into games/casa
#   foto      Cycles's own pictures of the room, to hold beside the game's
#
# With no step, all but the last. It works in $CASA (~/.cache/cnp-casa, about 3 GB); SPP is the samples a point (96:
# an hour or so on twenty threads, 2 to try). BLENDER and PYTHON say which ones to use.
set -e
Q=$(cd "$(dirname "$0")" && pwd); R=$(cd "$Q/../.." && pwd); export CASA=${CASA:-$HOME/.cache/cnp-casa}; mkdir -p "$CASA"; SPP=${SPP:-96}
PYTHON=${PYTHON:-python3}
b() {
    if [ -n "$BLENDER" ]; then "$BLENDER" --background --python-exit-code 1 --python "$Q/$1" -- "${@:2}"
    else flatpak run --command=blender --env=CASA="$CASA" --filesystem="$CASA" --filesystem="$R":ro org.blender.Blender --background --python-exit-code 1 --python "$Q/$1" -- "${@:2}"; fi
}
for s in ${@:-prendi scena prepara cuoci monta}; do
    echo "== $s"
    case $s in
        prendi)  "$PYTHON" "$Q/casa_prendi.py" "$Q/lista.txt" ;;
        scena)   "$PYTHON" "$Q/casa_tinte.py"; b casa_scena.py; b casa_controlla.py ;;
        prepara) b casa_prepara.py; b casa_esporta.py ;;
        cuoci)   b casa_cuoci.py colori 4; b casa_cuoci.py giorno $SPP; b casa_cuoci.py sera $SPP; b casa_cuoci.py coperto $((SPP < 24 ? SPP : 24)) ;;
        monta)   D=${CASA_OUT:-$R/games/casa/mods/casa}; mkdir -p "$D"; rm -f "$D"/casa_*.gltf "$D"/casa_*.bin; "$PYTHON" "$Q/casa_monta.py"
                 { echo "--!strict"; echo "-- The house's models, one a group of things (tools/casa)."; echo "return {"; for f in "$D"/casa_*.gltf; do echo "    \"$(basename "$f" .gltf)\","; done; echo "} :: { string }"; } > "$D/modelli.luau" ;;
        foto)    b casa_foto.py giorno 64 1280 divano cucina scrivania; b casa_foto.py sera 64 1280 divano cucina scrivania ;;
        *) echo "no such step: $s"; exit 1 ;;
    esac
done
