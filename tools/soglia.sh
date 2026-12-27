#!/bin/bash
# La soglia: la battaglia dell'ultimo nemico, su sette mondi paralleli (games/soglia).
#
#   tools/soglia.sh                # un server e un client
#   tools/soglia.sh --fresh        # butta via il mondo salvato
#   tools/soglia.sh -- --shot 20   # quello dopo -- va al client
#
# Mondo, chiavi e log stanno in worlds/soglia/ (ignorata da git).
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="${BUILD:-$ROOT/build-release}"
SEED="${SEED:-1}"
PORT="${PORT:-25461}"
NAME="${NAME:-${USER:-giocatore}}"
HERE="${CNP_SOGLIA_DIR:-$ROOT/worlds/soglia}"

FRESH=0
CLIENT_ARGS=()
while [ $# -gt 0 ]; do
    case "$1" in
        --fresh) FRESH=1 ;;
        --)      shift; CLIENT_ARGS=("$@"); break ;;
        -h|--help) sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "soglia.sh: non conosco '$1' (--fresh, -- ARGOMENTI DEL CLIENT)"; exit 2 ;;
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
# Il terreno salvato resta com'era: quando le arene cambiano si rifa' il mondo.
GROUND="$(cat "$ROOT"/games/soglia/mods/soglia/layout.luau "$ROOT"/games/soglia/mods/soglia/*_pianta.luau | sha1sum | cut -c1-16)"
if [ "$FRESH" = 1 ] || [ "$(cat "$HERE/terreno" 2>/dev/null)" != "$GROUND" ]; then
    rm -f "$HERE"/soglia.world*
    echo "== mondo salvato cancellato (nuovo, o le arene sono cambiate)"
fi
echo "$GROUND" > "$HERE/terreno"
if ss -uln 2>/dev/null | grep -q ":$PORT "; then
    echo "soglia.sh: la porta UDP $PORT è già in uso; PORT=25466 tools/soglia.sh"
    exit 1
fi

# Se i luoghi sono cambiati da quando il mondo è stato salvato si rifanno (qui
# nessuno costruisce). Borsa e battaglia restano.
PLACE="$(cat "$ROOT"/games/soglia/mods/soglia/layout.luau | sha1sum | cut -c1-40)"
if [ -f "$HERE/soglia.world" ] && [ "$(cat "$HERE/soglia.place" 2>/dev/null)" != "$PLACE" ]; then
    echo "== il luogo è cambiato: lo rifaccio, tenendo borsa e missioni"
    python3 - "$HERE/soglia.world" <<'PY' || { echo "soglia.sh: non riesco ad aggiornare il mondo; prova --fresh"; exit 1; }
import sqlite3, sys
db = sqlite3.connect(sys.argv[1])
with db:
    for table in ("chunks", "node_meta", "containers", "players"):
        db.execute(f"DELETE FROM {table}")
db.close()
PY
fi
echo "$PLACE" > "$HERE/soglia.place"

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
"$SRV" --listen "$PORT" --ticks 0 --seed "$SEED" --owner "$NAME" \
    --mods "$ROOT/games/soglia/mods" --textures "$ROOT/games/soglia/textures" \
    --fallback-textures "$ROOT/assets/textures" --world-file "$HERE/soglia.world" \
    > "$HERE/server.log" 2>&1 &
SERVER=$!
for _ in $(seq 1 300); do
    grep -q "listening on UDP" "$HERE/server.log" 2>/dev/null && break
    if ! kill -0 "$SERVER" 2>/dev/null; then
        echo "soglia.sh: il server si è fermato:"; tail -20 "$HERE/server.log"; exit 1
    fi
    sleep 0.1
done

cat <<INFO

== La soglia

  Sette portali, sette mondi, una tacca ciascuno. Sinistro premuto: si spara.
  I solchi viola aprono il nocciolo, il nocciolo toglie la tacca e chiude il mondo.
  /battaglia capo ricomincia; /battaglia 1-7 porta in un mondo, 0 sull'anello;
  apri N scopre il nocciolo, togli N toglie la tacca, ferma e via i suoi colpi.
  /entita 1-6, giro, misura: solo il corpo, da guardare e misurare.
  Log: $HERE/server.log

INFO

echo "== entro come $NAME"
"$CLI" --connect 127.0.0.1 --port "$PORT" --name "$NAME" \
    --player-key "$HERE/player.key" ${CLIENT_ARGS[@]+"${CLIENT_ARGS[@]}"} || true
