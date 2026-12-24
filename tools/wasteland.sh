#!/bin/bash
# Il sandbox (i mod di mods/) con un portale verso la wasteland di Tobia, lo
# sposo maledetto: una strada mezza sepolta sotto la tempesta di sabbia, un
# aereo capovolto con il suo Meccanico, il forte dei Moltiplicati, quattro
# passeggeri corrotti nei rottami, la chiesetta e il carrozzone di Tobia.
#
#   tools/wasteland.sh                 # un server con due stanze e un client nel sandbox
#   tools/wasteland.sh --fresh         # butta via i due mondi salvati
#   tools/wasteland.sh -- --shot 20    # quello dopo -- va al client
#   tools/wasteland.sh -- --room wasteland # si nasce già dentro
#
# Mondi, chiavi e log stanno in worlds/wasteland/ (ignorata da git).
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="${BUILD:-$ROOT/build-release}"
SEED="${SEED:-1}"
PORT="${PORT:-25451}"
NAME="${NAME:-${USER:-giocatore}}"
HERE="${CNP_WASTELAND_DIR:-$ROOT/worlds/wasteland}"

FRESH=0
CLIENT_ARGS=()
while [ $# -gt 0 ]; do
    case "$1" in
        --fresh) FRESH=1 ;;
        --)      shift; CLIENT_ARGS=("$@"); break ;;
        -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "wasteland.sh: non conosco '$1' (--fresh, -- ARGOMENTI DEL CLIENT)"; exit 2 ;;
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
    rm -f "$HERE"/sandbox.world* "$HERE"/wasteland.world*
    echo "== mondi salvati cancellati"
fi

if ss -uln 2>/dev/null | grep -q ":$PORT "; then
    echo "wasteland.sh: la porta UDP $PORT è già in uso; PORT=25456 tools/wasteland.sh"
    exit 1
fi

# Un mondo salvato tiene i blocchi com'erano: se il luogo è cambiato da allora si
# rifà da capo (qui nessuno costruisce). Borsa, monete e missioni restano.
PLACE="$(cat "$ROOT/games/wasteland/mods/wasteland/layout.luau" | sha1sum | cut -c1-40)"
if [ -f "$HERE/wasteland.world" ] && [ "$(cat "$HERE/wasteland.place" 2>/dev/null)" != "$PLACE" ]; then
    echo "== il luogo è cambiato: lo rifaccio, tenendo borsa e missioni"
    python3 - "$HERE/wasteland.world" <<'PY' || { echo "wasteland.sh: non riesco ad aggiornare il mondo; prova --fresh"; exit 1; }
import sqlite3, sys
db = sqlite3.connect(sys.argv[1])
with db:
    for table in ("chunks", "node_meta", "containers", "players"):
        db.execute(f"DELETE FROM {table}")
db.close()
PY
fi

echo "$PLACE" > "$HERE/wasteland.place"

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

echo "== avvio il server (sandbox e wasteland) sulla porta $PORT"
# --ticks 0: senza, un server in ascolto si ferma dopo 50 s.
"$SRV" --listen "$PORT" --ticks 0 --seed "$SEED" --portals \
    --room sandbox --mods "$ROOT/mods" --world-file "$HERE/sandbox.world" \
        --portal-to @wasteland/0 \
    --room wasteland --mods "$ROOT/games/wasteland/mods" --textures "$ROOT/games/wasteland/textures" \
        --fallback-textures "$ROOT/assets/textures" \
        --world-file "$HERE/wasteland.world" --portal-to @sandbox/0 \
    > "$HERE/server.log" 2>&1 &
SERVER=$!
for _ in $(seq 1 300); do
    [ "$(grep -c "listening on UDP" "$HERE/server.log" 2>/dev/null)" -ge 2 ] && break
    if ! kill -0 "$SERVER" 2>/dev/null; then
        echo "wasteland.sh: il server si è fermato:"; tail -20 "$HERE/server.log"; exit 1
    fi
    sleep 0.1
done
if [ "$(grep -c "listening on UDP" "$HERE/server.log")" -lt 2 ]; then
    echo "wasteland.sh: le due stanze non ascoltano dopo 30 s:"; tail -20 "$HERE/server.log"; exit 1
fi

cat <<INFO

== La wasteland di Tobia

  Cammina nella prima apertura del sandbox. Il Meccanico sta davanti
  all'aereo capovolto, a sinistra della strada: clic destro per parlargli.
  La lista dei passeggeri è nell'autobus mezzo sepolto, più avanti: clic
  destro anche lì, poi sui passeggeri nei rottami. Il cancello alle spalle
  riporta nel sandbox. /wasteland (da amministratore) porta nei vari posti.
  Log: $HERE/server.log

INFO

echo "== entro come $NAME"
"$CLI" --connect 127.0.0.1 --port "$PORT" --name "$NAME" \
    --player-key "$HERE/player.key" ${CLIENT_ARGS[@]+"${CLIENT_ARGS[@]}"} || true
