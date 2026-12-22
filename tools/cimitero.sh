#!/bin/bash
# Il sandbox (i mod di mods/) con un portale verso il cimitero di Lisandra, la
# sposa maledetta: viali di tombe, mausolei, una cattedrale con cripta e
# ossario, il Becchino, i morti che si rialzano e quattro anime sotto la
# lapide sbagliata.
#
#   tools/cimitero.sh                 # un server con due stanze e un client nel sandbox
#   tools/cimitero.sh --fresh         # butta via i due mondi salvati
#   tools/cimitero.sh -- --shot 20    # quello dopo -- va al client
#   tools/cimitero.sh -- --room cimitero # si nasce già dentro
#
# Mondi, chiavi e log stanno in worlds/cimitero/ (ignorata da git).
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="${BUILD:-$ROOT/build-release}"
SEED="${SEED:-1}"
PORT="${PORT:-25441}"
NAME="${NAME:-${USER:-giocatore}}"
HERE="${CNP_CIMITERO_DIR:-$ROOT/worlds/cimitero}"

FRESH=0
CLIENT_ARGS=()
while [ $# -gt 0 ]; do
    case "$1" in
        --fresh) FRESH=1 ;;
        --)      shift; CLIENT_ARGS=("$@"); break ;;
        -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "cimitero.sh: non conosco '$1' (--fresh, -- ARGOMENTI DEL CLIENT)"; exit 2 ;;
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
    rm -f "$HERE"/sandbox.world* "$HERE"/cimitero.world*
    echo "== mondi salvati cancellati"
fi

if ss -uln 2>/dev/null | grep -q ":$PORT "; then
    echo "cimitero.sh: la porta UDP $PORT è già in uso; PORT=25446 tools/cimitero.sh"
    exit 1
fi

# Un mondo salvato tiene i blocchi com'erano: se il luogo è cambiato da allora si
# rifà da capo (qui nessuno costruisce). Borsa, monete e missioni restano.
PLACE="$(cat "$ROOT/games/cimitero/mods/cimitero/layout.luau" | sha1sum | cut -c1-40)"
if [ -f "$HERE/cimitero.world" ] && [ "$(cat "$HERE/cimitero.place" 2>/dev/null)" != "$PLACE" ]; then
    echo "== il luogo è cambiato: lo rifaccio, tenendo borsa e missioni"
    python3 - "$HERE/cimitero.world" <<'PY' || { echo "cimitero.sh: non riesco ad aggiornare il mondo; prova --fresh"; exit 1; }
import sqlite3, sys
db = sqlite3.connect(sys.argv[1])
with db:
    for table in ("chunks", "node_meta", "containers", "players"):
        db.execute(f"DELETE FROM {table}")
db.close()
PY
fi

echo "$PLACE" > "$HERE/cimitero.place"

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

echo "== avvio il server (sandbox e cimitero) sulla porta $PORT"
# --ticks 0: senza, un server in ascolto si ferma dopo 50 s.
"$SRV" --listen "$PORT" --ticks 0 --seed "$SEED" --portals \
    --room sandbox --mods "$ROOT/mods" --world-file "$HERE/sandbox.world" \
        --portal-to @cimitero/0 \
    --room cimitero --mods "$ROOT/games/cimitero/mods" --textures "$ROOT/games/cimitero/textures" \
        --fallback-textures "$ROOT/assets/textures" \
        --world-file "$HERE/cimitero.world" --portal-to @sandbox/0 \
    > "$HERE/server.log" 2>&1 &
SERVER=$!
for _ in $(seq 1 300); do
    [ "$(grep -c "listening on UDP" "$HERE/server.log" 2>/dev/null)" -ge 2 ] && break
    if ! kill -0 "$SERVER" 2>/dev/null; then
        echo "cimitero.sh: il server si è fermato:"; tail -20 "$HERE/server.log"; exit 1
    fi
    sleep 0.1
done
if [ "$(grep -c "listening on UDP" "$HERE/server.log")" -lt 2 ]; then
    echo "cimitero.sh: le due stanze non ascoltano dopo 30 s:"; tail -20 "$HERE/server.log"; exit 1
fi

cat <<INFO

== Il cimitero di Lisandra

  Cammina nella prima apertura del sandbox. Il Becchino sta alla capanna a
  sinistra del viale: clic destro per parlargli. Clic destro anche sulle
  anime. Combattendo senza farsi colpire sale il grado (D, C, B, A, S...),
  che serve ad accendere i bracieri. Il cancello riporta nel sandbox.
  /cimitero (da amministratore) porta nei vari posti.
  Log: $HERE/server.log

INFO

echo "== entro come $NAME"
"$CLI" --connect 127.0.0.1 --port "$PORT" --name "$NAME" \
    --player-key "$HERE/player.key" ${CLIENT_ARGS[@]+"${CLIENT_ARGS[@]}"} || true
