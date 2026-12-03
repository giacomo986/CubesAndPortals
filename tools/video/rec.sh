#!/usr/bin/env bash
# Registra a mano il gioco: un tasto avvia, lo stesso tasto ferma.
#   tools/video/rec.sh        avvia o ferma (il comando da legare a un tasto, es. Pausa)
#   tools/video/rec.sh stop   ferma, se sta registrando
# Registra lo schermo su cui c'è la finestra del gioco, a 60 fps, e solo
# l'audio del gioco (non YouTube, non le notifiche). I file vanno in
# $CNP_VIDEO_DIR/manual/ (di solito ~/Video/CubesAndPortals-video/manual/),
# col nome dell'ora: clip-AAAAMMGG-HHMMSS.mkv. Serve X11 (x11grab), pactl,
# xdotool e ffmpeg. Vedi docs/VIDEO.it.md, "Registrare a mano".
# Avvio: un clic "camera"; fine: un "complete". Non suonano nel video.
set -u
V="${CNP_VIDEO_DIR:-$HOME/Video/CubesAndPortals-video}"
OUT="$V/manual"
RUN="${XDG_RUNTIME_DIR:-/tmp}/cnp-rec"
SND=/usr/share/sounds/freedesktop/stereo
mkdir -p "$OUT" "$RUN"

beep() { paplay "$SND/$1.oga" >/dev/null 2>&1 & }

stop() {
    [ -f "$RUN/pid" ] || return 1
    local pid; pid=$(cat "$RUN/pid")
    kill -INT "$pid" 2>/dev/null
    for _ in $(seq 50); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
    # Il gioco torna sulle casse, i moduli si tolgono.
    local def; def=$(pactl get-default-sink)
    for si in $(cat "$RUN/inputs" 2>/dev/null); do pactl move-sink-input "$si" "$def" 2>/dev/null; done
    for m in $(cat "$RUN/modules" 2>/dev/null); do pactl unload-module "$m" 2>/dev/null; done
    rm -f "$RUN/pid" "$RUN/inputs" "$RUN/modules"
    beep complete
    return 0
}

if [ "${1:-}" = stop ] || [ -f "$RUN/pid" ]; then stop; exit; fi

# Lo schermo: quello che contiene il centro della finestra del gioco.
win=$(xdotool search --onlyvisible --name '^Cubes and Portals$' 2>/dev/null | head -1)
geo=""
if [ -n "$win" ]; then
    eval "$(xdotool getwindowgeometry --shell "$win")"
    cx=$((X + WIDTH / 2)); cy=$((Y + HEIGHT / 2))
    while read -r g; do
        if [[ $g =~ ^([0-9]+)x([0-9]+)\+([0-9]+)\+([0-9]+)$ ]]; then
            w=${BASH_REMATCH[1]} h=${BASH_REMATCH[2]} ox=${BASH_REMATCH[3]} oy=${BASH_REMATCH[4]}
            if ((cx >= ox && cx < ox + w && cy >= oy && cy < oy + h)); then geo="$w $h $ox $oy"; fi
        fi
    done < <(xrandr | grep -oE ' connected( primary)? [0-9]+x[0-9]+\+[0-9]+\+[0-9]+' | grep -oE '[0-9]+x[0-9]+\+[0-9]+\+[0-9]+')
fi
[ -n "$geo" ] || geo=$(xrandr | grep -oE ' connected primary [0-9]+x[0-9]+\+[0-9]+\+[0-9]+' |
                      sed -E 's/.* ([0-9]+)x([0-9]+)\+([0-9]+)\+([0-9]+)/\1 \2 \3 \4/')
read -r w h ox oy <<<"$geo"

# L'audio: un'uscita finta per il gioco, rimandata alle casse; si registra quella.
def=$(pactl get-default-sink)
m1=$(pactl load-module module-null-sink sink_name=cnp_rec sink_properties=device.description=cnp_rec)
m2=$(pactl load-module module-loopback source=cnp_rec.monitor sink="$def" latency_msec=20)
echo "$m1 $m2" > "$RUN/modules"
inputs=$(LC_ALL=C pactl list sink-inputs | awk '
    /^Sink Input #/ { sub(/.*#/, ""); id = $0 }
    /application.process.binary = "cnp_client"/ { print id }')
for si in $inputs; do pactl move-sink-input "$si" cnp_rec; done
echo "$inputs" > "$RUN/inputs"

f="$OUT/clip-$(date +%Y%m%d-%H%M%S).mkv"
ffmpeg -loglevel error -nostdin \
    -thread_queue_size 1024 -f x11grab -framerate 60 -video_size "${w}x${h}" -draw_mouse 0 -i ":0.0+$ox,$oy" \
    -thread_queue_size 1024 -f pulse -i cnp_rec.monitor \
    -c:v libx264 -preset ultrafast -crf 16 -pix_fmt yuv420p -c:a flac \
    "$f" > "$RUN/ffmpeg.log" 2>&1 &
echo $! > "$RUN/pid"
[ -z "$inputs" ] && echo "il gioco non suonava: la registrazione è muta finché non riparte" >> "$RUN/ffmpeg.log"
beep camera-shutter
