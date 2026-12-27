#!/bin/bash
# Una foto (e il registro) di uno dei mondi della storia, da un punto scelto, senza toccare lo schermo:
# un server e un client di prova in una finestra Xephyr a parte, con le mod del mondo com'è e una di
# prova che mette il giocatore nel punto dato e lo fa guardare dove si vuole.
#
#   tools/world_shot.sh cimitero NOME X Y Z  DX DY DZ [SECONDI]
#
# LUAU=file aggiunge alla mod di prova dei passi suoi: riceve `p`, il giocatore, e `t`, i secondi da
# quando è stato messo lì, a ogni tick. CLIENT="..." sono altre opzioni del client. SRV_ARGS="..."
# del server. NODEBUG=1 toglie le scritte di servizio (F3); DO="9 click 3;14 key 1" preme tasti e bottoni del
# mouse (xdotool) a quei secondi; "9 down w;12 up w" li tiene giù, "9 move 6,-2" gira la testa (dieci volte tanto). GRAB="6 11 16" fotografa la finestra anche a quei secondi dall'avvio del client, e FILM="5 20"
# ne fa un video dal quinto secondo, lungo venti. BUILD=... per altri binari (di solito build-release; non ricompila). La foto va in
# worlds/world_shot/<mondo>_<nome>.png (ignorato da git), con accanto server.log e client.log.
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="${BUILD:-$ROOT/build-release}"
WORLD="$1"; NAME="$2"; X="$3"; Y="$4"; Z="$5"; DX="$6"; DY="$7"; DZ="$8"; AT="${9:-14}"
PORT="${PORT:-25431}"; D="${XDISPLAY:-:17}"
OUT="$ROOT/worlds/world_shot"
T="$(mktemp -d -t world_shot.XXXXXX)"
SERVER=""; XPID=""
cleanup() {
    [ -n "$SERVER" ] && kill "$SERVER" 2>/dev/null && wait "$SERVER" 2>/dev/null
    [ -n "$XPID" ] && kill "$XPID" 2>/dev/null
    rm -rf "$T"
}
trap cleanup EXIT
mkdir -p "$T/mods/world_shot" "$T/run" "$OUT"
for d in "$ROOT/games/$WORLD/mods"/*; do ln -s "$(readlink -f "$d")" "$T/mods/$(basename "$d")"; done
printf 'name = world_shot\nversion = 0.1.0\napi = 2\nside = server\nentry = init.luau\ndepends = %s\ndescription = test\ncapabilities =\n' "$WORLD" > "$T/mods/world_shot/mod.conf"
{
    echo 'local t, placed, seen, ids = 0.0, false, 0, {} :: { number }'
    echo 'local function each(p: number, t: number, dt: number)'
    [ -n "${LUAU:-}" ] && cat "$LUAU"
    echo 'end'
    cat <<LUA
core.event.on("core:tick", function(ev)
    local p = core.players()[1]
    if p == nil then return end
    t += ev.dt
    if t < 2 then return end
    if not placed then
        core.player_place(p, $X, $Y, $Z, $DX, $DY, $DZ)
        core.log("world_shot: placed")
        placed = true
    end
    each(p, t - 2, ev.dt)
end)
LUA
} > "$T/mods/world_shot/init.luau"
DISPLAY="${DISPLAY:-:0}" Xephyr "$D" -screen "${SCREEN:-1280x720}" -ac -br -title world_shot > /dev/null 2>&1 &
XPID=$!
sleep 1.5
"$BUILD/src/server/cnp_server" --listen "$PORT" --ticks 0 --seed 1 --mods "$T/mods" --textures "$ROOT/games/$WORLD/textures" \
    --fallback-textures "$ROOT/assets/textures" --world-file "$T/w.db" --key-file "$T/server.key" ${SRV_ARGS:-} > "$OUT/server.log" 2>&1 &
SERVER=$!
for _ in $(seq 1 100); do grep -q "listening on UDP" "$OUT/server.log" && break; sleep 0.2; done
grep -q "listening on UDP" "$OUT/server.log" || { echo "il server non parte:"; tail -30 "$OUT/server.log"; exit 1; }
cd "$T/run"
(
    export DISPLAY="$D"
    all="${NODEBUG:+7 key F3;}${DO:-}"
    from=$(date +%s.%N)
    IFS=';'
    for step in $all; do
        at="${step%% *}"
        sleep "$(awk "BEGIN{d=$at-($(date +%s.%N)-$from); printf \"%.2f\", (d>0 ? d : 0)}")"
        w="$(xdotool search --name Portals 2> /dev/null | tail -1)"
        [ -n "$w" ] && xdotool windowfocus "$w" 2> /dev/null
        # Giù e su con un fotogramma o due in mezzo: più in fretta il gioco non li vede.
        what="${step#* }"; b="${what#* }"
        case "$what" in
            key*)   xdotool keydown "$b"; sleep 0.09; xdotool keyup "$b" ;;
            down*)  case "$b" in [123]) xdotool mousedown "$b" ;; *) xdotool keydown "$b" ;; esac ;;
            up*)    case "$b" in [123]) xdotool mouseup "$b" ;; *) xdotool keyup "$b" ;; esac ;;
            move*)  for _ in 1 2 3 4 5 6 7 8 9 10; do xdotool mousemove_relative -- "${b%,*}" "${b#*,}"; sleep 0.03; done ;;
            click*) xdotool mousedown "$b"; sleep 0.09; xdotool mouseup "$b" ;;
        esac
    done
) &
for g in ${GRAB:-}; do
    ( sleep "$g"; ffmpeg -y -loglevel error -f x11grab -video_size "${SCREEN:-1280x720}" -i "$D" -frames:v 1 "$OUT/${WORLD}_${NAME}_$g.png" ) &
done
if [ -n "${FILM:-}" ]; then
    ( sleep "${FILM% *}"; ffmpeg -y -loglevel error -f x11grab -framerate 30 -video_size "${SCREEN:-1280x720}" -i "$D" -t "${FILM#* }" \
        -c:v libx264 -preset fast -crf 23 -pix_fmt yuv420p "$OUT/${WORLD}_$NAME.mp4" ) &
fi
# Con dei tasti da premere il client è quello di un giocatore (con --play-seconds li ignora): lo ferma timeout.
if [ -n "${DO:-}${NODEBUG:-}" ]; then
    LAST=""; LIMIT="${AT%.*}"
else
    LAST="--shot $AT --play-seconds $((${AT%.*} + 2))"; LIMIT=$((${AT%.*} + 60))
fi
DISPLAY="$D" timeout "$LIMIT" "$BUILD/src/client/cnp_client" --connect 127.0.0.1 --port "$PORT" --name prova \
    --player-key "$T/player.key" $LAST ${CLIENT:-} > "$OUT/client.log" 2>&1 || true
grep -iE "error|disabled|refused|world_shot" "$OUT/server.log" | head -20 || true
grep -iE "error|disabled" "$OUT/client.log" | head -10 || true
[ -n "$LAST" ] || { ls "$OUT/${WORLD}_${NAME}"_*; exit 0; }
[ -f bench/play.png ] || { echo "nessuna foto:"; tail -20 "$OUT/client.log"; exit 1; }
cp bench/play.png "$OUT/${WORLD}_$NAME.png"
echo "$OUT/${WORLD}_$NAME.png"
