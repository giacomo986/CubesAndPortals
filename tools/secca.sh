#!/bin/bash
# La Secca, il mare di nebbia dove aspetta la Lanterna, la sentinella di Vela.
# Si comincia già a bordo della Morsalto: i portali qui non arrivano.
#
#   tools/secca.sh                 # un server e un client
#   tools/secca.sh --viaggio       # si parte dalla sandbox: /morsalto, si sale
#                                  # dalla corda (clic destro) e si parla con
#                                  # Nina, a prua; Vela apre la strada (serve
#                                  # la cartella degli add-on, ADDONS=...)
#   tools/secca.sh --fresh         # butta via il mondo salvato
#   tools/secca.sh -- --shot 20    # quello dopo -- va al client
#
# Mondo, chiavi e log stanno in worlds/secca/ (ignorata da git).
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="${BUILD:-$ROOT/build-release}"
SEED="${SEED:-1}"
PORT="${PORT:-25471}"
NAME="${NAME:-${USER:-giocatore}}"
HERE="${CNP_SECCA_DIR:-$ROOT/worlds/secca}"

ADDONS="${ADDONS:-$ROOT/../CubesAndPortals-addons}"

FRESH=0
TRIP=0
CLIENT_ARGS=()
while [ $# -gt 0 ]; do
    case "$1" in
        --fresh) FRESH=1 ;;
        --viaggio) TRIP=1 ;;
        --)      shift; CLIENT_ARGS=("$@"); break ;;
        -h|--help) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "secca.sh: non conosco '$1' (--viaggio, --fresh, -- ARGOMENTI DEL CLIENT)"; exit 2 ;;
    esac
    shift
done

if [ ! -f "$BUILD/build.ninja" ]; then
    echo "== configuro $BUILD (Release)"
    cmake -S "$ROOT" -B "$BUILD" -G Ninja -DCMAKE_BUILD_TYPE=Release > /dev/null
fi
echo "== compilo cnp_server e cnp_client"
cmake --build "$BUILD" -j --target cnp_server cnp_client | tail -1

SRV="$BUILD/src/server/cnp_server"
CLI="$BUILD/src/client/cnp_client"

mkdir -p "$HERE"
if [ "$FRESH" = 1 ]; then
    rm -f "$HERE"/secca.world* "$HERE"/sandbox.world*
    echo "== mondo salvato cancellato"
fi
if ss -uln 2>/dev/null | grep -q ":$PORT "; then
    echo "secca.sh: la porta UDP $PORT è già in uso; PORT=25476 tools/secca.sh"
    exit 1
fi

# Se i luoghi sono cambiati da quando il mondo è stato salvato si rifanno (qui
# nessuno costruisce). Borsa e battaglia restano.
PLACE="$(cat "$ROOT"/games/secca/mods/secca/{layout,schiena}.luau | sha1sum | cut -c1-40)"
if [ -f "$HERE/secca.world" ] && [ "$(cat "$HERE/secca.place" 2>/dev/null)" != "$PLACE" ]; then
    echo "== il luogo è cambiato: lo rifaccio, tenendo borsa e missioni"
    python3 - "$HERE/secca.world" <<'PY' || { echo "secca.sh: non riesco ad aggiornare il mondo; prova --fresh"; exit 1; }
import sqlite3, sys
db = sqlite3.connect(sys.argv[1])
with db:
    for table in ("chunks", "node_meta", "containers", "players"):
        db.execute(f"DELETE FROM {table}")
db.close()
PY
fi
echo "$PLACE" > "$HERE/secca.place"

SERVER=""
# SIGTERM fa salvare e chiudere: aspetta, così i file restano interi.
stop_server() {
    [ -n "$SERVER" ] || return 0
    kill -0 "$SERVER" 2>/dev/null || return 0
    kill -TERM "$SERVER" 2>/dev/null || true
    wait "$SERVER" 2>/dev/null || true
}
trap stop_server EXIT
trap 'exit 130' INT TERM

echo "== avvio il server sulla porta $PORT"
# --ticks 0: senza, un server in ascolto si ferma dopo 50 s.
ROOMS=() SECCA=() WORLDS=1
if [ "$TRIP" = 1 ]; then
    WORLDS=2
    mkdir -p "$HERE/addons"
    for m in morsalto vela; do
        [ -d "$ADDONS/$m" ] || { echo "secca.sh: non trovo $ADDONS/$m; ADDONS=CARTELLA tools/secca.sh --viaggio"; exit 1; }
        ln -sfn "$(cd "$ADDONS/$m" && pwd)" "$HERE/addons/$m"
    done
    ROOMS=(--room sandbox --mods "$ROOT/mods" --user-mods "$HERE/addons" --world-file "$HERE/sandbox.world")
    SECCA=(--room secca)
fi
"$SRV" --listen "$PORT" --ticks 0 --seed "$SEED" ${ROOMS[@]+"${ROOMS[@]}"} ${SECCA[@]+"${SECCA[@]}"} \
    --mods "$ROOT/games/secca/mods" --textures "$ROOT/games/secca/textures" \
    --fallback-textures "$ROOT/assets/textures" --world-file "$HERE/secca.world" \
    > "$HERE/server.log" 2>&1 &
SERVER=$!
for _ in $(seq 1 300); do
    [ "$(grep -c "listening on UDP" "$HERE/server.log" 2>/dev/null)" -ge "$WORLDS" ] && break
    if ! kill -0 "$SERVER" 2>/dev/null; then
        echo "secca.sh: il server si è fermato:"; tail -20 "$HERE/server.log"; exit 1
    fi
    sleep 0.1
done

cat <<INFO

== La Secca

  Vela è a prua: clic destro per parlarle, e si comincia. Al timone: W e S
  le vele, A e D il timone, clic sinistro i cannoni, clic destro l'urlo di
  Vela (al buio). /secca 1, 2, 3 o fine (da amministratore) saltano alle parti.
  Con --viaggio si nasce nella sandbox: /morsalto, clic destro sulla corda per
  salire, poi clic destro su Nina, a prua. Al timone F attracca e riparte. Vela
  riporta a casa chi glielo chiede.
  Log: $HERE/server.log

INFO

echo "== entro come $NAME"
"$CLI" --connect 127.0.0.1 --port "$PORT" --name "$NAME" \
    --player-key "$HERE/player.key" ${CLIENT_ARGS[@]+"${CLIENT_ARGS[@]}"} || true
