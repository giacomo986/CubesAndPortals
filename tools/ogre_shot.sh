#!/bin/bash
# Una foto dell'orco (mods/ogre) dentro il gioco, per vedere un suo ballo come lo vede un giocatore:
# un server e un client di prova, con una copia della mod che mette il giocatore nella piazza
# guardando +z e l'orco 24 nodi davanti, girato verso di lui, con il clip scelto; il client
# scatta (--shot) e se ne va.
#
#   tools/ogre_shot.sh                      # tarantella, foto a 16 s
#   tools/ogre_shot.sh valzer               # un altro clip: idle, walk, valzer, tarantella, inchino, stordito
#   tools/ogre_shot.sh inchino 14.8         # e il secondo della foto (l'orco arriva verso 4 s dall'avvio)
#   XEPHYR=1 tools/ogre_shot.sh             # in una finestra Xephyr a parte, senza toccare lo schermo
#
# La foto va in worlds/ogre_shot/<clip>.png (ignorato da git). Usa i binari di build-release
# (BUILD=... per altri) senza ricompilarli. Il --quick (un processo solo) non va bene: lì
# l'orco si vede come una scatola.
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="${BUILD:-$ROOT/build-release}"
CLIP="${1:-tarantella}"
AT="${2:-16}"
PORT="${PORT:-25398}"
OUT="$ROOT/worlds/ogre_shot"
T="$(mktemp -d -t ogre_shot.XXXXXX)"
SERVER=""

cleanup() {
    [ -n "$SERVER" ] && kill "$SERVER" 2>/dev/null && wait "$SERVER" 2>/dev/null
    [ -n "${XPID:-}" ] && kill "$XPID" 2>/dev/null
    rm -rf "$T"
}
trap cleanup EXIT

# Ogni mod del sandbox com'è; dell'orco tutto tranne init.luau, che è quello di prova.
mkdir -p "$T/mods/ogre" "$T/run" "$OUT"
for d in "$ROOT"/mods/*/; do
    n="$(basename "$d")"
    [ "$n" = ogre ] || ln -s "$d" "$T/mods/$n"
done
for f in "$ROOT"/mods/ogre/*; do
    [ "$(basename "$f")" = init.luau ] || ln -s "$f" "$T/mods/ogre/"
done
sed "s/__CLIP__/$CLIP/" > "$T/mods/ogre/init.luau" <<'LUAU'
--!strict
-- tools/ogre_shot.sh: the first player in the plaza facing +z, the ogre 24 nodes ahead playing one clip.
local MODEL = core.register_model("ogre:ogre", "ogre.gltf")
core.ecs.component("ogre:ogre", { "hp" })
local id, t, placed = 0, 0.0, false
core.event.on("core:tick", function(ev)
    t += ev.dt
    if id ~= 0 or t < 3 then return end
    local ps = core.players()
    if #ps == 0 then return end
    local px, py, pz = core.player_pos(ps[1])
    if px == nil then return end
    if not placed then
        core.player_place(ps[1], 40.5, py, 47, 0, 0.05, 1)
        placed = true
        return
    end
    local x, z = 40.5, 47 + 24
    id = core.ecs.spawn("ogre:ogre", x, py, z) or 0
    if id == 0 then return end
    core.ecs.visible(id, true)
    core.ecs.model(id, MODEL)
    core.ecs.set(id, "yaw", math.atan2(-(40.5 - x), -(47 - z)))
    core.ecs.clip(id, "__CLIP__")
    print("ogre_shot: the ogre is dancing __CLIP__")
end)
LUAU

if [ "${XEPHYR:-0}" = 1 ]; then
    Xephyr :7 -screen 1280x720 -ac -br -title "ogre_shot" > /dev/null 2>&1 &
    XPID=$!
    export DISPLAY=:7
    sleep 2
fi

"$BUILD/src/server/cnp_server" --listen "$PORT" --ticks 0 --seed 1 --mods "$T/mods" \
    --world-file "$T/w.world" --key-file "$T/server.key" > "$T/server.log" 2>&1 &
SERVER=$!
for _ in $(seq 1 100); do
    grep -q "listening on UDP" "$T/server.log" && break
    sleep 0.3
done
grep -q "listening on UDP" "$T/server.log" || { echo "ogre_shot.sh: il server non parte:"; tail -20 "$T/server.log"; exit 1; }

cd "$T/run"
timeout 90 "$BUILD/src/client/cnp_client" --connect 127.0.0.1 --port "$PORT" --name ogre_shot \
    --player-key "$T/player.key" --shot "$AT" --play-seconds "$(awk "BEGIN{print $AT + 3}")" > "$T/client.log" 2>&1 || true
grep -q "ogre_shot: the ogre is dancing" "$T/server.log" || { echo "ogre_shot.sh: l'orco non è comparso:"; tail -20 "$T/server.log"; exit 1; }
[ -f bench/play.png ] || { echo "ogre_shot.sh: nessuna foto:"; tail -20 "$T/client.log"; exit 1; }
cp bench/play.png "$OUT/$CLIP.png"
echo "$OUT/$CLIP.png"
