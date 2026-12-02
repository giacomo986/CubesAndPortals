#!/bin/bash
# Un mondo per girare video: quello di tools/track.sh (la piazza, tutti i mondi
# sbloccati, tu proprietario) in worlds/film/, a parte dal mondo in cui giochi,
# con la mod tools/film_mods/film in ogni stanza:
#
#   - l'ora ferma, niente meteo, niente fame, la borsa tenuta se muori;
#     /time noon|dusk|night per la luce che vuoi;
#   - /mark NOME   tiene il posto e lo sguardo della telecamera (con la stanza);
#     /shot        li elenca; /shot NOME o /shot N ci torna, da qualunque stanza;
#     /shot next   il successivo nell'ordine in cui li hai fatti; /unmark NOME.
#
#   tools/film.sh                  # la prima volta crea il mondo, poi lo riprende
#   tools/film.sh --fresh          # butta via il mondo delle riprese e i segni
#   NAME=Giacomo tools/film.sh     # il nome che si vede sopra il personaggio
#   tools/film.sh -- --ui-size 3   # quello dopo -- va al client
#   tools/film.sh --server         # solo il server; i client a parte, uno per ripresa:
#     build-release/src/client/cnp_client --connect 127.0.0.1 --port 25321 --name NOME \
#         --player-key worlds/film/player.key [--use-at ... --walk-path ...]
#
# La scaletta del video, con i comandi per arrivare a ogni ripresa:
# docs/VIDEO.it.md.
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export CNP_TRACK_DIR="${CNP_TRACK_DIR:-$ROOT/worlds/film}"
export CNP_EXTRA_USER_MODS="$ROOT/tools/film_mods"
export PORT="${PORT:-25321}"
export CNP_ALWAYS_OWNER=1

ARGS=()
FRESH=0
for a in "$@"; do
    [ "$a" = "--fresh" ] && FRESH=1
    [ "$a" = "--server" ] && { export CNP_NO_CLIENT=1; continue; }
    [ "$a" = "-h" ] || [ "$a" = "--help" ] && { sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'; exit 0; }
    ARGS+=("$a")
done
# La prima volta: --fresh, che ti fa proprietario (creativo, /time, /go, /tp).
if [ "$FRESH" = 0 ] && [ ! -f "$CNP_TRACK_DIR/sandbox.world" ]; then
    ARGS=(--fresh ${ARGS[@]+"${ARGS[@]}"})
fi

cat <<INFO
== Riprese
  F1 toglie mani, barra, mirino e HUD dei mondi; F11 schermo intero; V terza persona.
  /creative on per volare (F) senza danni, /time noon per la luce, /go STANZA e /tp X Y Z.
  /mark NOME dove sta la telecamera, /shot NOME per tornarci.
INFO

exec "$ROOT/tools/track.sh" ${ARGS[@]+"${ARGS[@]}"}
